import { fireEvent, render, screen } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import AuthPanel from './AuthPanel'

const learner = { id: 1, name: 'Alex Learner', email: 'learner@example.test', role: 'learner' }
const mentor = { id: 2, name: 'Sam Mentor', email: 'mentor@example.test', role: 'mentor' }

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json' } })
}

beforeEach(() => {
  window.history.replaceState(null, '', '/')
})

describe('authentication', () => {
  it('fills the learner demo, signs in with a CSRF token, displays scoped tickets and signs out', async () => {
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(json({ user: null, csrf_token: 'before' }))
      .mockResolvedValueOnce(json({ user: learner, csrf_token: 'after' }))
      .mockResolvedValueOnce(json({ tickets: [{ id: 1, title: 'My bug report', status: 'open', priority: 'normal', category: 'React' }] }))
      .mockResolvedValueOnce(json({ user: null, csrf_token: 'signed-out' }))
    vi.stubGlobal('fetch', fetchMock)
    render(<AuthPanel />)

    fireEvent.click(await screen.findByRole('button', { name: /learner demo/i }))
    expect(screen.getByLabelText('Email address')).toHaveValue(learner.email)
    fireEvent.click(screen.getByRole('button', { name: 'Sign in' }))
    expect(await screen.findByText('My bug report')).toBeInTheDocument()
    expect(window.location.pathname).toBe('/learner/dashboard')
    expect(fetchMock).toHaveBeenCalledWith('/api/session', expect.objectContaining({
      method: 'POST',
      headers: expect.objectContaining({ 'X-CSRF-Token': 'before' }),
    }))
    fireEvent.click(screen.getByRole('button', { name: 'Sign out' }))
    expect(await screen.findByRole('button', { name: 'Sign in' })).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/session', expect.objectContaining({
      method: 'DELETE',
      headers: expect.objectContaining({ 'X-CSRF-Token': 'after' }),
    }))
    expect(screen.queryByText('My bug report')).not.toBeInTheDocument()
    expect(window.location.pathname).toBe('/')
  })

  it('restores a mentor session and displays the mentor queue', async () => {
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(json({ user: mentor, csrf_token: 'token' }))
      .mockResolvedValueOnce(json({ tickets: [] }))
    vi.stubGlobal('fetch', fetchMock)
    render(<AuthPanel />)
    expect(await screen.findByText('Mentor queue')).toBeInTheDocument()
    expect(await screen.findByText('No support requests to display yet.')).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/mentor/dashboard', expect.anything())
  })

  it('shows a server-side forbidden response on the wrong role route', async () => {
    window.history.replaceState(null, '', '/mentor/dashboard')
    vi.stubGlobal('fetch', vi.fn()
      .mockResolvedValueOnce(json({ user: learner, csrf_token: 'token' }))
      .mockResolvedValueOnce(json({ error: 'You do not have access to this dashboard.' }, 403))
      .mockResolvedValueOnce(json({ tickets: [] })))
    render(<AuthPanel />)
    expect(await screen.findByRole('alert')).toHaveTextContent('You do not have access')
    fireEvent.click(screen.getByRole('button', { name: 'Return to my dashboard' }))
    expect(await screen.findByText('No support requests to display yet.')).toBeInTheDocument()
    expect(window.location.pathname).toBe('/learner/dashboard')
  })

  it('shows the API error for invalid credentials', async () => {
    vi.stubGlobal('fetch', vi.fn()
      .mockResolvedValueOnce(json({ user: null, csrf_token: 'token' }))
      .mockResolvedValueOnce(json({ error: 'Email or password is incorrect.' }, 401)))
    render(<AuthPanel />)
    fireEvent.click(await screen.findByRole('button', { name: /mentor demo/i }))
    fireEvent.click(screen.getByRole('button', { name: 'Sign in' }))
    expect(await screen.findByRole('alert')).toHaveTextContent('Email or password is incorrect.')
  })
})
