#!/usr/bin/env node

/**
 * Test script to debug parse_prd provider resolution
 */

import { findProjectRoot } from './dist/utils-DCyRt5c3.js';
import { parsePRD } from './dist/task-manager-sg5Oc0Ge.js';

const projectRoot = findProjectRoot();
console.log('Project root:', projectRoot);

const prdPath = '.taskmaster/docs/prd.txt';
const outputPath = '.taskmaster/tasks/tasks.json';
const numTasks = 10;

console.log('Calling parsePRD with:');
console.log('  prdPath:', prdPath);
console.log('  outputPath:', outputPath);
console.log('  numTasks:', numTasks);
console.log('  projectRoot:', projectRoot);

try {
  const result = await parsePRD(prdPath, outputPath, numTasks, {
    projectRoot,
    tag: 'master',
    force: true,
    research: false,
    commandName: 'parse-prd',
    outputType: 'mcp'
  });

  console.log('Result:', JSON.stringify(result, null, 2));
} catch (error) {
  console.error('Error:', error.message);
  console.error('Stack:', error.stack);
}
