import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import Dashboard from './Dashboard'
import type { TicketDetail, User } from './auth'

const learner: User = { id: 1, name: 'Alex Learner', email: 'learner@example.test', role: 'learner' }
const mentor: User = { id: 2, name: 'Sam Mentor', email: 'mentor@example.test', role: 'mentor' }
const ticket: TicketDetail = {
  id: 7, title: 'Stale React state', category: 'React', priority: 'high', status: 'open',
  description: 'The counter does not update.', reproduction_steps: 'Click Increment',
  expected_behavior: 'Count increases', actual_behavior: 'Count remains at zero',
  learner: { id: learner.id, name: learner.name }, mentor: null, resolution: null,
}

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json' } })
}

function dashboard(user: User) {
  render(<Dashboard role={user.role} user={user} csrfToken="csrf" onReturn={vi.fn()} onExpired={vi.fn()} />)
}

describe('ticket workflow', () => {
  it('submits a structured learner request and opens its details', async () => {
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(json({ tickets: [] }))
      .mockResolvedValueOnce(json({ ticket }, 201))
      .mockResolvedValueOnce(json({ ticket }))
    vi.stubGlobal('fetch', fetchMock)
    dashboard(learner)
    fireEvent.click(await screen.findByRole('button', { name: 'New request' }))
    const fields = [
      ['Title', ticket.title], ['Category', ticket.category], ['Priority', ticket.priority],
      ['Description', ticket.description], ['Reproduction steps', ticket.reproduction_steps],
      ['Expected behavior', ticket.expected_behavior], ['Actual behavior', ticket.actual_behavior],
    ] as const
    for (const [label, value] of fields) fireEvent.change(screen.getByLabelText(label), { target: { value } })
    fireEvent.click(screen.getByRole('button', { name: 'Submit request' }))
    expect(await screen.findByText('Support request created.')).toBeInTheDocument()
    fireEvent.click(await screen.findByRole('button', { name: /Stale React state/i }))
    expect(await screen.findByText(ticket.reproduction_steps)).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/tickets', expect.objectContaining({
      method: 'POST',
      headers: expect.objectContaining({ 'X-CSRF-Token': 'csrf' }),
      body: JSON.stringify({ ticket: { title: ticket.title, description: ticket.description, reproduction_steps: ticket.reproduction_steps,
        expected_behavior: ticket.expected_behavior, actual_behavior: ticket.actual_behavior, category: ticket.category, priority: ticket.priority } }),
    }))
    expect(screen.queryByRole('button', { name: 'Claim ticket' })).not.toBeInTheDocument()
  })

  it('lets the mentor claim and resolve a ticket with an explanation', async () => {
    const assigned = { ...ticket, status: 'in_progress', mentor: { id: mentor.id, name: mentor.name } }
    const resolved = { ...assigned, status: 'resolved', resolution: 'Use functional updates.' }
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(json({ tickets: [ticket] }))
      .mockResolvedValueOnce(json({ ticket }))
      .mockResolvedValueOnce(json({ ticket: assigned }))
      .mockResolvedValueOnce(json({ ticket: resolved }))
    vi.stubGlobal('fetch', fetchMock)
    dashboard(mentor)
    fireEvent.click(await screen.findByRole('button', { name: /Stale React state/i }))
    fireEvent.click(await screen.findByRole('button', { name: 'Claim ticket' }))
    expect(await screen.findByText('Ticket claimed.')).toBeInTheDocument()
    fireEvent.change(screen.getByLabelText('Resolution explanation'), { target: { value: resolved.resolution } })
    fireEvent.click(screen.getByRole('button', { name: 'Resolve ticket' }))
    expect(await screen.findByText(resolved.resolution)).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/tickets/7/resolve', expect.objectContaining({
      method: 'POST', body: JSON.stringify({ resolution: resolved.resolution }),
      headers: expect.objectContaining({ 'X-CSRF-Token': 'csrf' }),
    }))
    expect(screen.queryByRole('button', { name: 'Resolve ticket' })).not.toBeInTheDocument()
  })

  it('refreshes the queue when someone else claims the ticket first', async () => {
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(json({ tickets: [ticket] }))
      .mockResolvedValueOnce(json({ ticket }))
      .mockResolvedValueOnce(json({ error: 'This ticket is no longer available to claim.' }, 409))
      .mockResolvedValueOnce(json({ tickets: [] }))
    vi.stubGlobal('fetch', fetchMock)
    dashboard(mentor)
    fireEvent.click(await screen.findByRole('button', { name: /Stale React state/i }))
    fireEvent.click(await screen.findByRole('button', { name: 'Claim ticket' }))
    expect(await screen.findByRole('alert')).toHaveTextContent('no longer available')
    await waitFor(() => expect(screen.getByText('No support requests to display yet.')).toBeInTheDocument())
    expect(screen.queryByRole('button', { name: /Stale React state/i })).not.toBeInTheDocument()
  })
})
