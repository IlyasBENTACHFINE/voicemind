import { readFileSync } from "node:fs";
import path from "node:path";

export const LEGAL_DOCS = {
  privacy: { file: "privacy-policy.md", title: "Privacy Policy" },
  terms: { file: "terms-of-service.md", title: "Terms of Service" },
  "ai-disclosure": { file: "ai-processing-disclosure.md", title: "AI Processing Disclosure" },
  "delete-account": { file: "account-deletion.md", title: "Account Deletion" },
  "data-retention": { file: "data-retention.md", title: "Data Retention" },
} as const;

export type LegalSlug = keyof typeof LEGAL_DOCS;

/** Legal drafts live in docs/legal (single source of truth), read at build time. */
export function readLegal(slug: LegalSlug): string {
  return readFileSync(path.join(process.cwd(), "..", "..", "docs", "legal", LEGAL_DOCS[slug].file), "utf8");
}
