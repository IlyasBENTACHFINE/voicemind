// Extraction schema shared by the server pipeline. Mirrors
// apps/mobile/lib/features/ai_processing/domain/extraction_models.dart.
// The LLM output is untrusted: everything is validated and clamped here.

export const ITEM_TYPES = ["task", "event", "reminder", "note", "idea", "shopping_list"] as const;
export const PRIORITIES = ["none", "low", "medium", "high"] as const;
export const CATEGORIES = ["work", "personal", "health", "finance", "home", "learning", "shopping", "other"] as const;
export const RECURRENCES = ["daily", "weekly", "monthly", "yearly"] as const;

export type ItemType = typeof ITEM_TYPES[number];

export interface ExtractedItem {
  type: ItemType;
  title: string;
  description: string | null;
  date: string | null;
  time: string | null;
  end_time: string | null;
  timezone: string | null;
  priority: typeof PRIORITIES[number];
  category: string | null;
  recurrence: string | null;
  location: string | null;
  people: string[];
  list_items: string[];
  requires_clarification: boolean;
  clarification_question: string | null;
  source_text: string | null;
}

export interface ExtractionResult {
  language: string | null;
  summary: string | null;
  items: ExtractedItem[];
}

export const LIMITS = { maxItems: 50, maxTitle: 200, maxDescription: 2000, maxListItems: 100 };

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const TIME_RE = /^([01]\d|2[0-3]):[0-5]\d$/;

export function isRealDate(s: string): boolean {
  if (!DATE_RE.test(s)) return false;
  const [y, m, d] = s.split("-").map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  return dt.getUTCFullYear() === y && dt.getUTCMonth() === m - 1 && dt.getUTCDate() === d;
}

function str(v: unknown, max: number): string | null {
  if (typeof v !== "string") return null;
  // deno-lint-ignore no-control-regex -- strip control characters from model output
  const t = v.replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, "").trim();
  return t ? t.slice(0, max) : null;
}

function strList(v: unknown, maxItems: number, maxLen: number): string[] {
  if (!Array.isArray(v)) return [];
  return v.map((x) => str(x, maxLen)).filter((x): x is string => x !== null).slice(0, maxItems);
}

function oneOf<T extends readonly string[]>(v: unknown, allowed: T): T[number] | null {
  return typeof v === "string" && (allowed as readonly string[]).includes(v.toLowerCase())
    ? (v.toLowerCase() as T[number])
    : null;
}

export class SchemaError extends Error {}

/** Validates untrusted model output. Throws SchemaError if the shape is unusable. */
export function sanitizeExtraction(raw: unknown, timezone: string): ExtractionResult {
  if (typeof raw !== "object" || raw === null) throw new SchemaError("not an object");
  const obj = raw as Record<string, unknown>;
  if (!Array.isArray(obj.items)) throw new SchemaError("items missing");
  const items: ExtractedItem[] = [];
  for (const r of obj.items.slice(0, LIMITS.maxItems)) {
    if (typeof r !== "object" || r === null) continue;
    const i = r as Record<string, unknown>;
    const type = oneOf(i.type, ITEM_TYPES);
    const title = str(i.title, LIMITS.maxTitle);
    if (!type || !title) continue;
    const date = typeof i.date === "string" && isRealDate(i.date) ? i.date : null;
    const time = typeof i.time === "string" && TIME_RE.test(i.time) ? i.time : null;
    const endTime = typeof i.end_time === "string" && TIME_RE.test(i.end_time) ? i.end_time : null;
    const undatedAlert = (type === "event" || type === "reminder") && date === null && time === null;
    items.push({
      type,
      title,
      description: str(i.description, LIMITS.maxDescription),
      date,
      time,
      end_time: endTime,
      timezone,
      priority: oneOf(i.priority, PRIORITIES) ?? "none",
      category: oneOf(i.category, CATEGORIES),
      recurrence: oneOf(i.recurrence, RECURRENCES),
      location: str(i.location, 200),
      people: strList(i.people, 10, 80),
      list_items: strList(i.list_items, LIMITS.maxListItems, 120),
      requires_clarification: i.requires_clarification === true || undatedAlert,
      clarification_question: str(i.clarification_question, 300),
      source_text: str(i.source_text, 500),
    });
  }
  return {
    language: str(obj.language, 16),
    summary: str(obj.summary, 300),
    items,
  };
}

/** JSON schema handed to providers that support structured outputs. */
export const EXTRACTION_JSON_SCHEMA = {
  name: "voicemind_extraction",
  strict: true,
  schema: {
    type: "object",
    additionalProperties: false,
    required: ["language", "summary", "items"],
    properties: {
      language: { type: ["string", "null"] },
      summary: { type: ["string", "null"] },
      items: {
        type: "array",
        items: {
          type: "object",
          additionalProperties: false,
          required: [
            "type",
            "title",
            "description",
            "date",
            "time",
            "end_time",
            "priority",
            "category",
            "recurrence",
            "location",
            "people",
            "list_items",
            "requires_clarification",
            "clarification_question",
            "source_text",
          ],
          properties: {
            type: { type: "string", enum: [...ITEM_TYPES] },
            title: { type: "string" },
            description: { type: ["string", "null"] },
            date: { type: ["string", "null"], description: "YYYY-MM-DD in the user's timezone" },
            time: { type: ["string", "null"], description: "HH:mm 24h" },
            end_time: { type: ["string", "null"] },
            priority: { type: "string", enum: [...PRIORITIES] },
            category: { type: ["string", "null"], enum: [...CATEGORIES, null] },
            recurrence: { type: ["string", "null"], enum: [...RECURRENCES, null] },
            location: { type: ["string", "null"] },
            people: { type: "array", items: { type: "string" } },
            list_items: { type: "array", items: { type: "string" } },
            requires_clarification: { type: "boolean" },
            clarification_question: { type: ["string", "null"] },
            source_text: { type: ["string", "null"] },
          },
        },
      },
    },
  },
} as const;
