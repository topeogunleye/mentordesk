export type Role = 'learner' | 'mentor'
export type User = { id: number; name: string; email: string; role: Role }
export type Session = { user: User | null; csrf_token: string }
export type Ticket = { id: number; title: string; category: string; priority: string; status: string }

export type TicketInput = {
  title: string
  description: string
  reproduction_steps: string
  expected_behavior: string
  actual_behavior: string
  category: string
  priority: string
}
export type TicketAction = 'claim' | 'resolve' | 'reopen'
export type TicketEvent = {
  id: number
  event_type: 'created' | 'claimed' | 'resolved' | 'reopened'
  created_at: string
  actor: { id: number; name: string; role: Role }
  details: { from?: string; status?: string; resolution?: string; reason?: string; previous_resolution?: string }
}
export type TicketDetail = Ticket & TicketInput & {
  learner: { id: number; name: string }
  mentor: { id: number; name: string } | null
  resolution: string | null
  events: TicketEvent[]
}
export class ApiError extends Error {
  readonly status: number

  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export async function api<T>(path: string, options: RequestInit = {}): Promise<T> {
  const response = await fetch(path, {
    ...options,
    cache: 'no-store',
    credentials: 'same-origin',
    headers: { Accept: 'application/json', ...options.headers },
  })

  if (!response.ok) {
    const body = await response.json().catch(() => null)
    throw new ApiError(response.status, typeof body?.error === 'string' ? body.error : 'The request failed. Try again.')
  }

  return response.json() as Promise<T>
}

export function dashboardPath(role: Role) {
  return '/'+role+'/dashboard'
}
