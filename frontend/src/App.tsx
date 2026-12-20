import { useEffect, useState } from 'react'
import './App.css'

type Health = { api: 'online'; database: 'connected' | 'unavailable' }
type Phase = 'checking' | 'online' | 'offline'

function isHealthResponse(value: unknown): value is Health {
  if (typeof value !== 'object' || value === null) return false
  const health = value as Partial<Health>
  return health.api === 'online' &&
    (health.database === 'connected' || health.database === 'unavailable')
}

function App() {
  const [phase, setPhase] = useState<Phase>('checking')
  const [health, setHealth] = useState<Health | null>(null)
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    const controller = new AbortController()

    async function check() {
      try {
        const response = await fetch('/api/health', {
          signal: controller.signal,
          cache: 'no-store',
        })

        if (!response.ok && response.status !== 503) throw new Error('API unavailable')
        const result: unknown = await response.json()
        if (!isHealthResponse(result)) throw new Error('Invalid health response')

        if (!controller.signal.aborted) {
          setHealth(result)
          setPhase('online')
        }
      } catch {
        if (!controller.signal.aborted) {
          setHealth(null)
          setPhase('offline')
        }
      }
    }

    void check()
    return () => controller.abort()
  }, [attempt])

  function retry() {
    setPhase('checking')
    setHealth(null)
    setAttempt((previous) => previous + 1)
  }

  const ready = phase === 'online' && health?.database === 'connected'
  const apiLabel = phase === 'checking' ? 'Checking' : phase === 'online' ? 'Online' : 'Offline'
  const databaseLabel =
    phase === 'checking' ? 'Checking' : health?.database === 'connected' ? 'Connected' :
      health?.database === 'unavailable' ? 'Unavailable' : 'Waiting for API'

  return (
    <div className="app-shell">
      <header className="app-header">
        <div className="brand-mark" aria-hidden="true">M</div>
        <div className="wordmark">MentorDesk</div>
        <span className="header-caption">Developer support</span>
      </header>

      <main className="main-content">
        <div className="intro">
          <p className="eyebrow">Development environment</p>
          <h1>Welcome to MentorDesk.</h1>
          <p>Check that the application can reach its API and PostgreSQL database.</p>
        </div>

        <section className="health-panel" aria-labelledby="health-heading">
          <div className="panel-heading">
            <div>
              <h2 id="health-heading">System status</h2>
              <p className="summary" role="status">
                {phase === 'checking' ? 'Checking services...' :
                  ready ? 'Both services are ready.' :
                    'Some services need attention.'}
              </p>
            </div>
            <button type="button" onClick={retry} disabled={phase === 'checking'}>
              {phase === 'checking' ? 'Checking...' : 'Check again'}
            </button>
          </div>

          <div className="status-grid">
            <StatusCard title="Rails API" description="Application server" label={apiLabel} />
            <StatusCard title="PostgreSQL" description="Database connection" label={databaseLabel} />
          </div>
          {phase === 'offline' && (
            <p className="notice">The API could not be reached. Check that the Rails server is running, then retry.</p>
          )}
          {health?.database === 'unavailable' && (
            <p className="notice">The API is reachable, but PostgreSQL is unavailable. Check the database service, then retry.</p>
          )}
        </section>
      </main>
    </div>
  )
}

function StatusCard({ title, description, label }: { title: string; description: string; label: string }) {
  const tone = label === 'Online' || label === 'Connected' ? 'success' :
    label === 'Offline' || label === 'Unavailable' ? 'error' : 'pending'

  return (
    <article className="status-card">
      <div>
        <h3>{title}</h3>
        <p>{description}</p>
      </div>
      <span className={`status-tag ${tone}`}>
        <span aria-hidden="true" className="status-dot" />
        {label}
      </span>
    </article>
  )
}

export default App
