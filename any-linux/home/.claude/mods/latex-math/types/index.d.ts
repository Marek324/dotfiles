export type Rendered =
  | { ok: true; png: string; columns: number; rows: number }
  | { ok: false }

declare module 'claude-code' {
  interface PluginState {
    'latex-math': { images: Shaped<Record<string, Rendered>> }
  }
}
