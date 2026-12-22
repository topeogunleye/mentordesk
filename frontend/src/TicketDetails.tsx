import type { FormEvent } from 'react'
import type { TicketAction, TicketDetail, User } from './auth'
import TicketHistory from './TicketHistory'

function TicketDetails({ ticket, user, pending, onClose, onTransition }: {
  ticket: TicketDetail
  user: User
  pending: boolean
  onClose: () => void
  onTransition: (action: TicketAction, explanation?: string) => void
}) {
  function resolve(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const explanation = new FormData(event.currentTarget).get('resolution')
    if (typeof explanation === 'string') onTransition('resolve', explanation)
  }

  function reopen(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const reason = new FormData(event.currentTarget).get('reason')
    if (typeof reason === 'string') onTransition('reopen', reason)
  }

  const canReopen = ticket.status === 'resolved' && (
    (user.role === 'learner' && ticket.learner.id === user.id) ||
    (user.role === 'mentor' && ticket.mentor?.id === user.id)
  )

  return (
    <section className="ticket-detail" aria-labelledby="ticket-detail-heading">
      <div className="tickets-heading">
        <div>
          <p className="eyebrow">Ticket #{ticket.id}</p>
          <h3 id="ticket-detail-heading">{ticket.title}</h3>
        </div>
        <button className="secondary-button" onClick={onClose} disabled={pending}>Close details</button>
      </div>
      <dl className="ticket-details-grid">
        <div><dt>Status</dt><dd>{ticket.status.replace('_', ' ')}</dd></div>
        <div><dt>Priority</dt><dd>{ticket.priority}</dd></div>
        <div><dt>Learner</dt><dd>{ticket.learner.name}</dd></div>
        <div><dt>Assigned mentor</dt><dd>{ticket.mentor?.name ?? 'Unassigned'}</dd></div>
        <div className="detail-full"><dt>Description</dt><dd>{ticket.description}</dd></div>
        <div className="detail-full"><dt>Reproduction steps</dt><dd>{ticket.reproduction_steps}</dd></div>
        <div><dt>Expected behavior</dt><dd>{ticket.expected_behavior}</dd></div>
        <div><dt>Actual behavior</dt><dd>{ticket.actual_behavior}</dd></div>
        {ticket.resolution && <div className="resolution-detail detail-full"><dt>Resolution</dt><dd>{ticket.resolution}</dd></div>}
      </dl>
      {user.role === 'mentor' && ticket.status === 'open' && (
        <button className="primary-button" onClick={() => onTransition('claim')} disabled={pending}>{pending ? 'Claiming…' : 'Claim ticket'}</button>
      )}
      {user.role === 'mentor' && ticket.status === 'in_progress' && ticket.mentor?.id === user.id && (
        <form className="resolution-form" onSubmit={resolve}>
          <label htmlFor="resolution">Resolution explanation</label>
          <textarea id="resolution" name="resolution" rows={4} required disabled={pending} placeholder="Explain the fix and how to verify it." />
          <button className="primary-button" disabled={pending} type="submit">{pending ? 'Resolving…' : 'Resolve ticket'}</button>
        </form>
      )}
      {canReopen && (
        <form className="resolution-form" onSubmit={reopen}>
          <label htmlFor="reopen-reason">Reopening reason</label>
          <textarea id="reopen-reason" name="reason" rows={3} required disabled={pending} placeholder="Describe what still needs attention." />
          <p className="muted">Reopening returns this request to the queue for a new assignment.</p>
          <button className="secondary-button" disabled={pending} type="submit">{pending ? 'Reopening…' : 'Reopen ticket'}</button>
        </form>
      )}
      <TicketHistory events={ticket.events} />
    </section>
  )
}

export default TicketDetails
