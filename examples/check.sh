#!/bin/bash
# Example check. Replace with the quick checks of your project.
set -e
npm run lint
npm run typecheck
npm test
