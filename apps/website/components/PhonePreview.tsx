// A stylized, HTML-only preview of the app's review screen (not a screenshot).
export function PhonePreview({ caption }: { caption: string }) {
  return (
    <figure className="mx-auto w-[280px]" dir="ltr" lang="en">
      <div className="rounded-[2.5rem] border-[10px] border-ink bg-paper p-4 shadow-2xl shadow-primary/20 dark:border-black">
        <div className="mx-auto mb-4 h-1.5 w-16 rounded-full bg-ink/20" />
        <p className="text-xs font-semibold uppercase tracking-wide text-primary">Review</p>
        <p className="mb-3 text-lg font-bold text-ink">3 items found</p>
        {[
          ["#635BFF", "Meeting with Sarah", "Tomorrow · 10:00"],
          ["#F59E0B", "Call my dentist", "Friday · 09:00"],
          ["#EC4899", "Shopping list", "Milk · Eggs"],
        ].map(([c, t, s]) => (
          <div key={t} className="mb-2 flex items-center gap-3 rounded-2xl bg-white p-3 shadow-sm">
            <span className="h-8 w-8 rounded-xl" style={{ background: c }} />
            <span>
              <span className="block text-sm font-semibold text-ink">{t}</span>
              <span className="block text-xs text-ink/60">{s}</span>
            </span>
          </div>
        ))}
        <div className="mt-4 rounded-full bg-primary py-2.5 text-center text-sm font-semibold text-white">Approve all</div>
      </div>
      <figcaption className="mt-3 text-center text-xs opacity-60">{caption}</figcaption>
    </figure>
  );
}
