import { useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { api, ApiError, dashboardPath } from './auth'
import type { Role, Session, Ticket } from './auth'

const demoMode = import.meta.env.DEV || import.meta.env.VITE_DEMO_MODE === 'true'
const demoPassword = 'mentordesk-demo'

function requestedRole(): Role | null {
  if (window.location.pathname === '/learner/dashboard') return 'learner'
  if (window.location.pathname === '/mentor/dashboard') return 'mentor'
  return null
}

function AuthPanel() {
  const [session, setSession] = useState<Session | null>(null)
  const [error, setError] = useState('')
  const [pending, setPending] = useState(false)
  const [attempt, setAttempt] = useState(0)
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [dashboardRole, setDashboardRole] = useState<Role | null>(requestedRole)

  useEffect(() => {
    const controller = new AbortController()
    api<Session>('/api/session', { signal: controller.signal })
      .then(result => {
        if (!controller.signal.aborted) setSession(result)
      })
      .catch(() => {
        if (!controller.signal.aborted) setError('Could not check your session. Please try again.')
      })
    return () => controller.abort()
  }, [attempt])

  useEffect(() => {
    if (!session?.user) return
    const role = dashboardRole ?? session.user.role
    window.history.replaceState(null, '', dashboardPath(role))
  }, [session?.user, dashboardRole])

  function goToDashboard(role: Role) {
    setDashboardRole(role)
  }

  function quickFill(role: Role) {
    setEmail(role+'@example.test')
    setPassword(demoPassword)
    setError('')
  }

  async function signIn(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!session || pending) return
    setPending(true)
    setError('')
    try {
      const result = await api<Session>('/api/session', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': session.csrf_token },
        body: JSON.stringify({ email, password }),
      })
      setSession(result)
      setPassword('')
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Could not sign in. Check your connection.')
      if (err instanceof ApiError && err.status === 422) setAttempt(previous => previous + 1)
    } finally {
      setPending(false)
    }
  }

  async function signOut() {
    if (!session || pending) return
    setPending(true)
    setError('')
    try {
      const result = await api<Session>('/api/session', {
        method: 'DELETE',
        headers: { 'X-CSRF-Token': session.csrf_token },
      })
      setSession(result)
      setDashboardRole(null)
      setEmail('')
      window.history.replaceState(null, '', '/')
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Could not sign out. Check your connection.')
      if (err instanceof ApiError && err.status === 422) setAttempt(previous => previous + 1)
    } finally {
      setPending(false)
    }
  }

  if (!session) {
    return (
      <section className="auth-panel">
        <h1>Welcome to MentorDesk</h1>
        {error ? <><p role="alert">{error}</p><button className="primary-button" onClick={() => { setError(''); setAttempt(previous => previous + 1) }}>Retry</button></> :
          <p role="status">Checking your session…</p>}
      </section>
    )
  }

  if (session.user) {
    const user = session.user
    const role = dashboardRole ?? user.role
    return (
      <section className="auth-panel">
        <div className="dashboard-heading">
          <div>
            <p className="eyebrow">{user.role} workspace</p>
            <h1>Welcome, {user.name}.</h1>
            <p className="muted">{user.email}</p>
          </div>
          <button className="secondary-button" type="button" onClick={signOut} disabled={pending}>{pending ? 'Signing out…' : 'Sign out'}</button>
        </div>
        {error && <p className="form-error" role="alert">{error}</p>}
        <Dashboard key={user.id + role} role={role} ownRole={user.role} onReturn={() => goToDashboard(user.role)}
          onExpired={() => { setSession(null); setAttempt(previous => previous + 1) }} />
      </section>
    )
  }

  return (
    <section className="auth-panel sign-in-panel">
      <div className="sign-in-copy">
        <p className="eyebrow">Developer support</p>
        <h1>Get unstuck, together.</h1>
        <p className="muted">A focused workspace for learners to report bugs and mentors to guide them toward a solution.</p>
        {demoMode && (
          <div className="demo-options">
            <h2>Explore a demo workspace</h2>
            <p className="muted">Choose a role to fill the demo credentials.</p>
            <button type="button" className="demo-button" onClick={() => quickFill('learner')} disabled={pending}>
              <strong>Learner demo</strong><span>Submit and track your requests</span>
            </button>
            <button type="button" className="demo-button" onClick={() => quickFill('mentor')} disabled={pending}>
              <strong>Mentor demo</strong><span>Review and support learners</span>
            </button>
          </div>
        )}
      </div>
      <form className="sign-in-form" onSubmit={signIn}>
        <h2>Sign in</h2>
        <p className="muted">Enter your workspace credentials.</p>
        <label htmlFor="email">Email address</label>
        <input id="email" type="email" autoComplete="username" value={email} onChange={event => setEmail(event.target.value)} required disabled={pending} />
        <label htmlFor="password">Password</label>
        <input id="password" type="password" autoComplete="current-password" value={password} onChange={event => setPassword(event.target.value)} required disabled={pending} />
        {error && <p className="form-error" role="alert">{error}</p>}
        <button type="submit" className="primary-button" disabled={pending}>{pending ? 'Signing in…' : 'Sign in'}</button>
      </form>
    </section>
  )
}

function Dashboard({ role, ownRole, onReturn, onExpired }: { role: Role; ownRole: Role; onReturn: () => void; onExpired: () => void }) {
  const [tickets, setTickets] = useState<Ticket[] | null>(null)
  const [error, setError] = useState<{ message: string; status: number } | null>(null)
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    const controller = new AbortController()
    api<{ tickets: Ticket[] }>('/api'+dashboardPath(role), { signal: controller.signal })
      .then(data => {
        if (!controller.signal.aborted) setTickets(data.tickets)
      })
      .catch(err => {
        if (!controller.signal.aborted) {
          setError({ message: err instanceof ApiError ? err.message : 'Could not load tickets.', status: err instanceof ApiError ? err.status : 0 })
        }
      })
    return () => controller.abort()
  }, [role, attempt])

  return (
    <div className="dashboard-content">
      <nav className="dashboard-nav" aria-label="Workspace">
        <a href={dashboardPath(ownRole)} aria-current={role === ownRole ? 'page' : undefined} onClick={event => { event.preventDefault(); onReturn() }}>My dashboard</a>
      </nav>
      <h2>{role === 'learner' ? 'My support requests' : 'Mentor queue'}</h2>
      {error ? (
        <>
          <p className="form-error" role="alert">{error.message}</p>
          {error.status === 403 ? <button className="secondary-button" onClick={onReturn}>Return to my dashboard</button> :
            error.status === 401 ? <button className="secondary-button" onClick={onExpired}>Sign in again</button> :
              <button className="secondary-button" onClick={() => { setError(null); setAttempt(previous => previous + 1) }}>Retry</button>}
        </>
      ) : tickets === null ? <p role="status">Loading support requests…</p> : tickets.length === 0 ? (
        <p className="muted">No support requests to display yet.</p>
      ) : (
        <ul className="ticket-list">
          {tickets.map(ticket => (
            <li key={ticket.id}>
              <div><strong>{ticket.title}</strong><p className="muted">{ticket.category} · {ticket.priority} priority</p></div>
              <span className="ticket-status">{ticket.status.replace('_', ' ')}</span>
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}

export default AuthPanel
