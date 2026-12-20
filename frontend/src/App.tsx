import AuthPanel from './AuthPanel'
import HealthPanel from './HealthPanel'
import './App.css'

function App() {
  return (
    <div className="app-shell">
      <header className="app-header">
        <div className="brand-mark" aria-hidden="true">M</div>
        <div className="wordmark">MentorDesk</div>
        <span className="header-caption">Developer support</span>
      </header>

      <main className="main-content">
        <AuthPanel />
        <HealthPanel />
      </main>
    </div>
  )
}

export default App
