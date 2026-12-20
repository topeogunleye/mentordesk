import { fireEvent, render, screen } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'
import HealthPanel from './HealthPanel'

function healthResponse(database: 'connected' | 'unavailable') {
  return new Response(JSON.stringify({ api: 'online', database }), {
    status: database === 'connected' ? 200 : 503,
    headers: { 'Content-Type': 'application/json' },
  })
}

describe('system status', () => {
  it('shows both services as ready after a successful health check', async () => {
    const fetchMock = vi.fn().mockResolvedValue(healthResponse('connected'))
    vi.stubGlobal('fetch', fetchMock)
    render(<HealthPanel />)

    expect(await screen.findByText('Both services are ready.')).toBeInTheDocument()
    expect(screen.getByText('Online')).toBeInTheDocument()
    expect(screen.getByText('Connected')).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/health', expect.objectContaining({ cache: 'no-store' }))
  })

  it('distinguishes a database failure from an offline API', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue(healthResponse('unavailable')))
    render(<HealthPanel />)

    expect(await screen.findByText('Unavailable')).toBeInTheDocument()
    expect(screen.getByText('Online')).toBeInTheDocument()
  })

  it('allows retrying when the API cannot be reached', async () => {
    const fetchMock = vi.fn()
      .mockRejectedValueOnce(new Error('Network error'))
      .mockResolvedValueOnce(healthResponse('connected'))
    vi.stubGlobal('fetch', fetchMock)
    render(<HealthPanel />)

    expect(await screen.findByText('Offline')).toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: 'Check again' }))

    expect(await screen.findByText('Both services are ready.')).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledTimes(2)
  })
})
