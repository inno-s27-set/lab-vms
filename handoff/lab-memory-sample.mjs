#!/usr/bin/env node
// Measure explicit process trees. Run on the host, outside a private PID namespace.
import {appendFileSync, readFileSync, readdirSync, writeFileSync} from 'node:fs';

const [output, durationText, ...specs] = process.argv.slice(2);
const duration = Number(durationText);
if (!output || !Number.isFinite(duration) || duration <= 0 || specs.length === 0) {
  console.error('Usage: node lab-memory-sample.mjs OUT.csv SECONDS launcher=PID editor=PID browser=PID');
  process.exit(2);
}
const groups = specs.map(spec => {
  const match = /^([a-z][a-z0-9_]*)=([1-9]\d*)$/.exec(spec);
  if (!match) throw new Error(`Expected name=PID, got ${spec}`);
  return {name: match[1], pid: Number(match[2])};
});
if (new Set(groups.map(group => group.name)).size !== groups.length) throw new Error('Duplicate group name');
const read = path => {try {return readFileSync(path, 'utf8');} catch {return null;}};
const kb = (text, key) => {
  const match = text && new RegExp(`^${key}:\\s+(\\d+) kB$`, 'm').exec(text);
  return match ? Number(match[1]) : null;
};
const started = performance.now();
let samples = 0, finished = false, peakRss = 0, peakPss = 0, minAvailable = Infinity;
const peaks = Object.fromEntries(groups.map(group => [group.name, {rssKb: 0, pssKb: null}]));
const header = ['timestamp', 'elapsed_seconds', ...groups.flatMap(group =>
  [`${group.name}_processes`, `${group.name}_rss_kb`, `${group.name}_pss_kb`]),
  'unique_processes', 'total_rss_kb', 'total_pss_kb', 'pss_readable_processes',
  'host_mem_total_kb', 'host_mem_available_kb'];
writeFileSync(output, header.join(',') + '\n');

function sample() {
  const table = new Map();
  for (const entry of readdirSync('/proc')) {
    if (!/^\d+$/.test(entry)) continue;
    const status = read(`/proc/${entry}/status`);
    const parent = status && /^PPid:\s+(\d+)/m.exec(status);
    const rss = kb(status, 'VmRSS');
    if (parent && rss !== null) table.set(Number(entry), {parent: Number(parent[1]), rss});
  }
  const children = new Map();
  for (const [pid, process] of table) {
    const list = children.get(process.parent) ?? [];
    list.push(pid);
    children.set(process.parent, list);
  }
  const pss = new Map();
  const unique = new Set();
  const totals = pids => {
    let rss = 0, proportional = 0, readable = 0;
    for (const pid of pids) {
      rss += table.get(pid).rss;
      if (!pss.has(pid)) pss.set(pid, kb(read(`/proc/${pid}/smaps_rollup`), 'Pss'));
      if (pss.get(pid) !== null) {proportional += pss.get(pid); readable++;}
    }
    return {rss, pss: pids.size > 0 && readable === pids.size ? proportional : null, readable};
  };
  const values = [];
  for (const group of groups) {
    const pids = new Set(), pending = [group.pid];
    while (pending.length) {
      const pid = pending.pop();
      if (!table.has(pid) || pids.has(pid)) continue;
      pids.add(pid);
      unique.add(pid);
      pending.push(...(children.get(pid) ?? []));
    }
    const sum = totals(pids);
    peaks[group.name].rssKb = Math.max(peaks[group.name].rssKb, sum.rss);
    if (sum.pss !== null) peaks[group.name].pssKb = Math.max(peaks[group.name].pssKb ?? 0, sum.pss);
    values.push(pids.size, sum.rss, sum.pss);
  }
  const total = totals(unique), memory = read('/proc/meminfo');
  const available = kb(memory, 'MemAvailable'), capacity = kb(memory, 'MemTotal');
  if (available !== null) minAvailable = Math.min(minAvailable, available);
  peakRss = Math.max(peakRss, total.rss);
  if (total.pss !== null) peakPss = Math.max(peakPss, total.pss);
  const elapsed = (performance.now() - started) / 1000;
  // Flush every sample: a stopped test must not lose its whole measurement.
  appendFileSync(output, [new Date().toISOString(), elapsed.toFixed(3), ...values,
    unique.size, total.rss, total.pss, total.readable, capacity, available].join(',') + '\n');
  samples++;
  return elapsed;
}
function finish() {
  if (finished) return;
  finished = true;
  clearInterval(timer);
  const elapsed = sample();
  console.log(JSON.stringify({samples, seconds: elapsed, groups, peaks,
    totalPeakRssKb: peakRss, totalPeakPssKb: peakPss || null,
    hostMinAvailableKb: Number.isFinite(minAvailable) ? minAvailable : null,
    note: 'Totals deduplicate process IDs. RSS counts shared pages repeatedly; PSS apportions them. Empty PSS means incomplete access. Host memory includes unrelated workloads. This is not an 8 GB usability result.'}, null, 2));
}
sample();
const timer = setInterval(() => {if (sample() >= duration) finish();}, 2000);
process.on('SIGTERM', finish);
process.on('SIGINT', finish);
