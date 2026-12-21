import type { FormEvent } from 'react'
import type { TicketInput } from './auth'

function TicketForm({ onSubmit, onCancel, pending }: {
  onSubmit: (input: TicketInput) => void
  onCancel: () => void
  pending: boolean
}) {
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const form = new FormData(event.currentTarget)
    const value = (name: string) => String(form.get(name) ?? '').trim()
    onSubmit({
      title: value('title'), description: value('description'), reproduction_steps: value('reproduction_steps'),
      expected_behavior: value('expected_behavior'), actual_behavior: value('actual_behavior'),
      category: value('category'), priority: value('priority'),
    })
  }

  return (
    <form className="ticket-form" onSubmit={submit} aria-labelledby="new-ticket-heading">
      <h3 id="new-ticket-heading">Create a support request</h3>
      <p className="muted">Give your mentor enough context to reproduce the problem.</p>
      <fieldset className="ticket-form-grid" disabled={pending}>
        <label htmlFor="ticket-title" className="detail-full">Title<input id="ticket-title" name="title" required placeholder="React state does not update as expected" /></label>
        <label htmlFor="ticket-category">Category<input id="ticket-category" name="category" required placeholder="React, Git, JavaScript…" /></label>
        <label htmlFor="ticket-priority">Priority<select id="ticket-priority" name="priority" defaultValue="normal">
          <option value="low">Low</option><option value="normal">Normal</option><option value="high">High</option><option value="urgent">Urgent</option>
        </select></label>
        <label htmlFor="ticket-description" className="detail-full">Description<textarea id="ticket-description" name="description" rows={3} required /></label>
        <label htmlFor="ticket-reproduction" className="detail-full">Reproduction steps<textarea id="ticket-reproduction" name="reproduction_steps" rows={3} required /></label>
        <label htmlFor="ticket-expected">Expected behavior<textarea id="ticket-expected" name="expected_behavior" rows={3} required /></label>
        <label htmlFor="ticket-actual">Actual behavior<textarea id="ticket-actual" name="actual_behavior" rows={3} required /></label>
      </fieldset>
      <div className="ticket-actions">
        <button className="primary-button" type="submit" disabled={pending}>{pending ? 'Submitting…' : 'Submit request'}</button>
        <button className="secondary-button" type="button" onClick={onCancel} disabled={pending}>Cancel</button>
      </div>
    </form>
  )
}

export default TicketForm
