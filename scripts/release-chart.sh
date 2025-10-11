#!/bin/bash
set -e

# Script to release a specific Helm chart
# Usage: ./scripts/release-chart.sh <chart-name> [release-it-args...]

CHART_NAME="$1"
shift

if [ -z "$CHART_NAME" ]; then
  echo "Error: Chart name is required"
  echo "Usage: ./scripts/release-chart.sh <chart-name> [release-it-args...]"
  echo ""
  echo "Available charts:"
  find . -name "Chart.yaml" -not -path "./node_modules/*" -not -path "./dist/*" | sed 's|./||' | sed 's|/Chart.yaml||' | sort
  exit 1
fi

# Check if chart exists
if [ ! -f "$CHART_NAME/Chart.yaml" ]; then
  echo "Error: Chart '$CHART_NAME' not found"
  echo ""
  echo "Available charts:"
  find . -name "Chart.yaml" -not -path "./node_modules/*" -not -path "./dist/*" | sed 's|./||' | sed 's|/Chart.yaml||' | sort
  exit 1
fi

# Check if config exists in chart folder
CONFIG_FILE="$CHART_NAME/.release-it.json"
if [ ! -f "$CONFIG_FILE" ]; then
  echo "Warning: No release-it config found at $CONFIG_FILE"
  echo "Generating config..."

  # Generate config from template
  cat > "$CONFIG_FILE" << 'EOF'
{
  "npm": {
    "publish": false
  },
  "git": {
    "tagName": "CHART_NAME_PLACEHOLDER/v${version}",
    "tagMatch": "CHART_NAME_PLACEHOLDER/v*",
    "commitMessage": "chore(CHART_NAME_PLACEHOLDER): release v${version}",
    "tagAnnotation": "Release CHART_NAME_PLACEHOLDER v${version}",
    "getLatestTagFromAllRefs": true,
    "requireCleanWorkingDir": false,
    "preset": "angular",
    "changelog": "git log --pretty=format:'* %s (%h)' ${from}...${to} -- CHART_NAME_PLACEHOLDER"
  },
  "github": {
    "release": true,
    "releaseName": "CHART_NAME_PLACEHOLDER v${version}",
    "releaseNotes": "See CHANGELOG.md for details"
  },
  "hooks": {
    "before:init": [
      "echo '🚀 Starting release for CHART_NAME_PLACEHOLDER'",
      "helm lint ."
    ],
    "after:bump": [
      "helm package . -d ../dist/",
      "git add Chart.yaml"
    ],
    "after:git:release": "echo '✅ CHART_NAME_PLACEHOLDER v${version} released'"
  },
  "plugins": {
    "@release-it/bumper": {
      "in": {
        "file": "Chart.yaml",
        "path": "version"
      },
      "out": {
        "file": "Chart.yaml",
        "path": "version"
      }
    },
    "@release-it/conventional-changelog": {
      "preset": {
        "name": "conventionalcommits"
      },
      "infile": "CHANGELOG.md",
      "header": "# Changelog\n\nAll notable changes to the CHART_NAME_PLACEHOLDER chart will be documented in this file.",
      "gitRawCommitsOpts": {
        "path": "."
      }
    }
  }
}
EOF

  # Replace placeholder with actual chart name
  sed -i "s/CHART_NAME_PLACEHOLDER/$CHART_NAME/g" "$CONFIG_FILE"

  echo "Generated config at $CONFIG_FILE"
fi

echo "Releasing $CHART_NAME..."
echo "Running from directory: $CHART_NAME/"
cd "$CHART_NAME"
release-it --config .release-it.json "$@"
