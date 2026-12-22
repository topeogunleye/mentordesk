import { useEffect, useState } from 'react'
import { api, ApiError, dashboardPath } from './auth'
import type { Role, Ticket, TicketAction, TicketDetail, TicketInput, User } from './auth'
import TicketForm from './TicketForm'
import TicketDetails from './TicketDetails'

type Props = { role: Role; user: User; csrfToken: string; onReturn: () => void; onExpired: () => void }
type Failure = { message: string; status: number }

function failure(err: unknown, fallback: string): Failure {
  return err instanceof ApiError ? { message: err.message, status: err.status } : { message: fallback, status: 0 }
}

function Dashboard({ role, user, csrfToken, onReturn, onExpired }: Props) {
  const [tickets, setTickets] = useState<Ticket[] | null>(null)
  const [listError, setListError] = useState<Failure | null>(null)
  const [attempt, setAttempt] = useState(0)
  const [creating, setCreating] = useState(false)
  const [selectedId, setSelectedId] = useState<number | null>(null)
  const [detail, setDetail] = useState<TicketDetail | null>(null)
  const [detailError, setDetailError] = useState<Failure | null>(null)
  const [detailAttempt, setDetailAttempt] = useState(0)
  const [pending, setPending] = useState(false)
  const [actionError, setActionError] = useState<Failure | null>(null)
  const [message, setMessage] = useState('')

  useEffect(() => {
    const controller = new AbortController()
    api<{ tickets: Ticket[] }>('/api'+dashboardPath(role), { signal: controller.signal })
      .then(data => { if (!controller.signal.aborted) setTickets(data.tickets) })
      .catch(err => { if (!controller.signal.aborted) setListError(failure(err, 'Could not load tickets.')) })
    return () => controller.abort()
  }, [role, attempt])

  useEffect(() => {
    if (selectedId === null) return
    const controller = new AbortController()
    api<{ ticket: TicketDetail }>('/api/tickets/'+selectedId, { signal: controller.signal })
      .then(data => { if (!controller.signal.aborted) setDetail(data.ticket) })
      .catch(err => { if (!controller.signal.aborted) setDetailError(failure(err, 'Could not load the ticket.')) })
    return () => controller.abort()
  }, [selectedId, detailAttempt])

  function refresh() {
    setListError(null)
    setTickets(null)
    setAttempt(previous => previous + 1)
    if (selectedId !== null) {
      setDetail(null)
      setDetailError(null)
      setDetailAttempt(previous => previous + 1)
    }
  }

  function openTicket(id: number) {
    setCreating(false)
    setActionError(null)
    setMessage('')
    setDetail(null)
    setDetailError(null)
    if (selectedId === id) setDetailAttempt(previous => previous + 1)
    setSelectedId(id)
  }

  async function mutate(path: string, body: object) {
    return api<{ ticket: TicketDetail }>(path, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': csrfToken },
      body: JSON.stringify(body),
    })
  }

  async function createTicket(input: TicketInput) {
    if (pending) return
    setPending(true)
    setActionError(null)
    try {
      const { ticket } = await mutate('/api/tickets', { ticket: input })
      setTickets(previous => [ticket, ...(previous ?? [])])
      setCreating(false)
      setSelectedId(null)
      setMessage('Support request created.')
    } catch (err) {
      setActionError(failure(err, 'Could not create the support request.'))
    } finally {
      setPending(false)
    }
  }

  async function transition(action: TicketAction, explanation?: string) {
    if (!detail || pending) return
    setPending(true)
    setActionError(null)
    setMessage('')
    try {
      const body = action === 'claim' ? {} : action === 'resolve' ? { resolution: explanation } : { reason: explanation }
      const { ticket } = await mutate('/api/tickets/'+detail.id+'/'+action, body)
      setDetail(ticket)
      setTickets(previous => previous?.map(item => item.id === ticket.id ? ticket : item) ?? [])
      const messages = { claim: 'Ticket claimed.', resolve: 'Ticket resolved.', reopen: 'Ticket reopened.' }
      setMessage(messages[action])
    } catch (err) {
      const problem = failure(err, 'Could not update the ticket.')
      setActionError(problem)
      if ([403, 404, 409].includes(problem.status)) {
        setSelectedId(null)
        setDetail(null)
        setTickets(null)
        setAttempt(previous => previous + 1)
      }
    } finally {
      setPending(false)
    }
  }

  return (
    <div className="dashboard-content">
      <nav className="dashboard-nav" aria-label="Workspace">
        <a href={dashboardPath(user.role)} aria-current={role === user.role ? 'page' : undefined} onClick={event => { event.preventDefault(); onReturn() }}>My dashboard</a>
      </nav>
      <div className="tickets-heading">
        <div><h2>{role === 'learner' ? 'My support requests' : 'Mentor queue'}</h2>
          {tickets && <p className="muted">{tickets.length} {tickets.length === 1 ? 'request' : 'requests'}</p>}
        </div>
        {tickets && !listError && <div className="ticket-actions">
          <button className="secondary-button" onClick={refresh} disabled={pending || creating}>Refresh</button>
          {role === 'learner' && user.role === 'learner' && <button className="primary-button" disabled={pending || creating} onClick={() => {
            setSelectedId(null)
            setCreating(true)
            setActionError(null)
            setMessage('')
          }}>New request</button>}
        </div>}
      </div>
      {message && <p className="action-success" role="status">{message}</p>}
      {actionError && <div className="form-error" role="alert">{actionError.message}
        {actionError.status === 401 && <button className="secondary-button" onClick={onExpired}>Sign in again</button>}
      </div>}
      {listError ? <>
        <p className="form-error" role="alert">{listError.message}</p>
        {listError.status === 403 ? <button className="secondary-button" onClick={onReturn}>Return to my dashboard</button> :
          listError.status === 401 ? <button className="secondary-button" onClick={onExpired}>Sign in again</button> :
            <button className="secondary-button" onClick={refresh}>Retry</button>}
      </> : tickets === null ? <p role="status">Loading support requests…</p> : <>
        {creating && <TicketForm onSubmit={createTicket} pending={pending} onCancel={() => { setCreating(false); setActionError(null) }} />}
        {tickets.length === 0 ? <p className="muted">No support requests to display yet.</p> :
          <ul className="ticket-list">
            {tickets.map(ticket => <li key={ticket.id}>
              <button type="button" className="ticket-link" disabled={pending || creating} aria-pressed={ticket.id === selectedId} onClick={() => openTicket(ticket.id)}>
                <div><strong>{ticket.title}</strong><p className="muted">{ticket.category} · {ticket.priority} priority</p></div>
                <span className={'ticket-status '+ticket.status}>{ticket.status.replace('_', ' ')}</span>
              </button>
            </li>)}
          </ul>}
        {selectedId !== null && (detailError ? <div className="ticket-detail">
          <p className="form-error" role="alert">{detailError.message}</p>
          <button className="secondary-button" onClick={detailError.status === 401 ? onExpired : refresh}>{detailError.status === 401 ? 'Sign in again' : 'Refresh tickets'}</button>
          <button className="secondary-button" onClick={() => setSelectedId(null)}>Close details</button>
        </div> : detail && detail.id === selectedId ? <TicketDetails key={detail.id} ticket={detail} user={user} pending={pending}
          onClose={() => { setSelectedId(null); setActionError(null) }} onTransition={transition} /> : <p role="status">Loading ticket details…</p>)}
      </>}
    </div>
  )
}

export default Dashboard
