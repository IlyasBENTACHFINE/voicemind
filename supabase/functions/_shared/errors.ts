// HTTP error contract shared with the mobile client
// (apps/mobile/lib/features/ai_processing/data/cloud_ai_client.dart).

export class HttpError extends Error {
  constructor(public status: number, public code: string, message?: string) {
    super(message ?? code);
  }
}

/** Maps reserve_ai_job exceptions (raised as plain messages) to HTTP. */
export function mapReserveError(message: string): HttpError {
  switch (message) {
    case "quota_exceeded":
      return new HttpError(402, "quota_exceeded");
    case "too_long":
      return new HttpError(413, "too_long");
    case "rate_limited":
      return new HttpError(429, "rate_limited");
    case "in_progress":
      return new HttpError(409, "in_progress");
    case "service_disabled":
    case "budget_exceeded":
      // Never reveal budget details to clients.
      return new HttpError(503, "service_disabled");
    default:
      return new HttpError(500, "internal");
  }
}
