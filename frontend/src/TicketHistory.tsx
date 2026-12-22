import type { TicketEvent } from './auth'

const eventLabels: Record<TicketEvent['event_type'], string> = {
  created: 'Request created',
  claimed: 'Ticket claimed',
  resolved: 'Ticket resolved',
  reopened: 'Ticket reopened',
}

function formatTimestamp(timestamp: string) {
  return new Date(timestamp).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' })
}

function TicketHistory({ events }: { events: TicketEvent[] }) {
  return (
    <section className="ticket-history" aria-labelledby="history-heading">
      <h4 id="history-heading">Activity history</h4>
      {events.length === 0 ? <p className="muted">No recorded activity yet.</p> : (
        <ol className="timeline">
          {events.map((event, index) => (
            <li key={event.id} className={'timeline-item '+event.event_type}>
              <div className="timeline-heading">
                <strong>{eventLabels[event.event_type]}</strong>
                <time dateTime={event.created_at}>{formatTimestamp(event.created_at)}</time>
              </div>
              <p className="muted">{event.actor.name} · {event.actor.role}</p>
              {event.details.from && event.details.status && (
                <p className="timeline-transition">{event.details.from.replace('_', ' ')} → {event.details.status.replace('_', ' ')}</p>
              )}
              {event.details.resolution && <p className="timeline-note">{event.details.resolution}</p>}
              {event.details.reason && <p className="timeline-note">{event.details.reason}</p>}
              {event.details.previous_resolution && events[index - 1]?.details.resolution !== event.details.previous_resolution && (
                <p className="timeline-note">Previous resolution: {event.details.previous_resolution}</p>
              )}
            </li>
          ))}
        </ol>
      )}
    </section>
  )
}

export default TicketHistory
