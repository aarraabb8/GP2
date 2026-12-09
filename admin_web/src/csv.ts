// CSV export (RFC 4180). Strings that a spreadsheet would run as a formula
// (= + - @ tab CR) get a leading apostrophe so an export can't execute anything.

export type Cell = string | number | boolean | null | undefined;

const cell = (v: Cell): string => {
  if (v === null || v === undefined) return '';
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  const s = /^[=+\-@\t\r]/.test(v) ? `'${v}` : v;
  return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
};

export function toCsv(header: string[], rows: Cell[][]): string {
  return [header, ...rows].map((r) => r.map(cell).join(',')).join('\r\n');
}

/** Starts a download. The BOM makes Excel read Arabic text as UTF-8. */
export function downloadCsv(filename: string, header: string[], rows: Cell[][]) {
  const blob = new Blob(['﻿', toCsv(header, rows)], { type: 'text/csv;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
