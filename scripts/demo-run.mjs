#!/usr/bin/env node
// Fake test run for listing screenshots: prints Playwright-style `[n/total]` lines that the panel's progress parser reads.
// Usage: node scripts/demo-run.mjs <total> <seconds> [failEvery]
const [total = 60, seconds = 240, failEvery = 0] = process.argv.slice(2).map(Number)
const specs = ['checkout', 'cart', 'search', 'profile', 'settings', 'billing', 'onboarding']
let n = 0
const timer = setInterval(() => {
  n += 1
  const spec = specs[n % specs.length]
  const failed = failEvery > 0 && n % failEvery === 0
  console.log(`[${n}/${total}] ${failed ? '✘' : '✓'} [chromium] › tests/${spec}.spec.ts:${10 + n}:3 › ${spec} flow ${n}`)
  if (n >= total) {
    clearInterval(timer)
    process.exit(0)
  }
}, (seconds * 1000) / total)
