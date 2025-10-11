# Release Management for Helm Monorepo

This monorepo uses [release-it](https://github.com/release-it/release-it) to manage versioning and releases for individual Helm charts. Each chart has its own `.release-it.json` configuration file inside its folder.

## Setup

1. Install dependencies:
```bash
npm install
```

2. (Optional) Configure GitHub token for releases:
```bash
export GITHUB_TOKEN="your_github_token"
```

## Quick Start

### List all available charts
```bash
npm run list-charts
```

### Release any chart
```bash
# Using the dynamic script
npm run release <chart-name>

# Or use specific shortcuts
npm run release:demo-umbrella
npm run release:whoami
```

### Examples
```bash
# Release demo-umbrella-chart
npm run release demo-umbrella-chart

# Release whoami
npm run release whoami

# Dry run to preview changes
npm run release whoami -- --dry-run

# Skip prompts (CI mode)
npm run release whoami -- --ci

# Specific version bump
npm run release whoami -- patch
npm run release whoami -- minor
npm run release whoami -- major
```

## Directory Structure

Each chart contains its own release configuration:

```
helm-learning/
├── demo-umbrella-chart/
│   ├── Chart.yaml              # Version managed by release-it
│   ├── CHANGELOG.md            # Auto-generated changelog
│   ├── .release-it.json        # Release configuration (in chart folder)
│   └── ...
├── whoami/
│   ├── Chart.yaml              # Version managed by release-it
│   ├── CHANGELOG.md            # Auto-generated changelog
│   ├── .release-it.json        # Release configuration (in chart folder)
│   └── ...
├── scripts/
│   └── release-chart.sh        # Dynamic release script
├── dist/                       # Packaged Helm charts (.tgz)
├── package.json                # npm scripts
└── RELEASE.md                  # This file
```

## How It Works

The release script (`scripts/release-chart.sh`) automatically:

1. **Detects the chart** - Validates that the chart exists in the repo
2. **Finds config** - Looks for `.release-it.json` inside the chart folder
3. **Auto-generates config** - Creates `.release-it.json` if it doesn't exist
4. **Runs release-it** - Executes from within the chart directory

This means each chart is self-contained with its own configuration!

## Release Workflow

When you release a chart, the following happens:

1. **Before init**: 
   - Prints starting message with emoji 🚀
   - Lints the Helm chart with `helm lint .`
   
2. **Version bump**: 
   - Updates the `version` field in `Chart.yaml`
   
3. **Changelog**: 
   - Generates/updates `CHANGELOG.md` inside the chart folder
   - Only includes commits that affect that specific chart
   
4. **Package**: 
   - Creates Helm package (.tgz) in `dist/` folder (parent directory)
   - Command: `helm package . -d ../dist/`
   
5. **Git commit**: 
   - Commits changes with format: `chore(chart-name): release vX.Y.Z`
   - Adds `Chart.yaml` to the commit
   
6. **Git tag**: 
   - Creates chart-specific tag: `<chart-name>/vX.Y.Z`
   
7. **Git push**: 
   - Pushes commits and tags to remote
   
8. **After release**:
   - Prints completion message with emoji ✅
   
9. **GitHub release**: 
   - Creates a GitHub release (if `GITHUB_TOKEN` is set)

## Chart Configuration

Each chart has its own `.release-it.json` file inside the chart folder:

### Example: `whoami/.release-it.json`

```json
{
  "npm": {
    "publish": false
  },
  "git": {
    "tagName": "whoami/v${version}",
    "tagMatch": "whoami/v*",
    "commitMessage": "chore(whoami): release v${version}",
    "tagAnnotation": "Release whoami v${version}",
    "getLatestTagFromAllRefs": true,
    "requireCleanWorkingDir": false,
    "preset": "angular",
    "changelog": "git log --pretty=format:'* %s (%h)' ${from}...${to} -- whoami"
  },
  "github": {
    "release": true,
    "releaseName": "whoami v${version}",
    "releaseNotes": "See CHANGELOG.md for details"
  },
  "hooks": {
    "before:init": [
      "echo '🚀 Starting release for whoami'",
      "helm lint ."
    ],
    "after:bump": [
      "helm package . -d ../dist/",
      "git add Chart.yaml"
    ],
    "after:git:release": "echo '✅ whoami v${version} released'"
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
      "header": "# Changelog\n\nAll notable changes to the whoami chart will be documented in this file.",
      "gitRawCommitsOpts": {
        "path": "."
      }
    }
  }
}
```

### Key Configuration Points

- **Relative paths**: All paths are relative to the chart folder (`.`, not `whoami/`)
- **Tag format**: `<chart-name>/v${version}` (e.g., `whoami/v1.0.0`)
- **Package output**: `../dist/` (goes to parent directory's dist folder)
- **Changelog path**: Filters commits to only this chart's directory

## Conventional Commits

Use conventional commit format for automatic changelog generation and version bumping:

### Commit Format
```
<type>(scope): <description>

[optional body]

[optional footer]
```

### Examples
```bash
# Patch version bump (0.1.0 -> 0.1.1)
git commit -m "fix(whoami): correct service port configuration"

# Minor version bump (0.1.0 -> 0.2.0)
git commit -m "feat(demo-umbrella-chart): add redis subchart"

# Major version bump (0.1.0 -> 1.0.0)
git commit -m "feat(whoami): redesign deployment structure

BREAKING CHANGE: changed service selector labels"

# No version bump (documentation, chores, etc.)
git commit -m "chore(demo-umbrella-chart): update README"
git commit -m "docs(whoami): add usage examples"
```

### Commit Types
- `feat`: New feature (minor bump)
- `fix`: Bug fix (patch bump)
- `BREAKING CHANGE`: Breaking change (major bump)
- `chore`: Maintenance tasks (no bump)
- `docs`: Documentation (no bump)
- `style`: Code style changes (no bump)
- `refactor`: Code refactoring (no bump)
- `test`: Tests (no bump)

## Chart-Specific Versioning

Each chart maintains its own independent version and tags:

```
demo-umbrella-chart/v0.1.0
demo-umbrella-chart/v0.2.0
demo-umbrella-chart/v1.0.0

whoami/v0.1.0
whoami/v0.2.0
whoami/v1.0.0
```

This allows you to:
- Release charts independently
- Version charts at different rates
- Maintain separate changelogs inside each chart
- Track chart-specific git history

## Adding New Charts

When you add a new chart to the repository:

1. Create the chart directory with `Chart.yaml`
2. The release script will automatically detect it
3. Configuration will be auto-generated on first release inside the chart folder

No manual configuration needed!

```bash
# Example: Create and release a new chart
helm create my-new-chart
npm run release my-new-chart
```

The script will create `my-new-chart/.release-it.json` automatically.

## Customizing Chart Release

To customize a chart's release behavior, edit its `.release-it.json` file:

### Disable GitHub releases
```json
"github": {
  "release": false
}
```

### Change tag format
```json
"git": {
  "tagName": "charts/${name}/v${version}"
}
```

### Add custom hooks
```json
"hooks": {
  "before:init": [
    "echo '🚀 Starting release'",
    "helm lint .",
    "helm template . > /dev/null"
  ],
  "after:bump": [
    "helm dependency update",
    "helm package . -d ../dist/",
    "git add Chart.yaml Chart.lock"
  ]
}
```

### Update appVersion along with version
```json
"plugins": {
  "@release-it/bumper": {
    "in": [
      {
        "file": "Chart.yaml",
        "path": "version"
      },
      {
        "file": "Chart.yaml",
        "path": "appVersion"
      }
    ],
    "out": [
      {
        "file": "Chart.yaml",
        "path": "version"
      },
      {
        "file": "Chart.yaml",
        "path": "appVersion"
      }
    ]
  }
}
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Release Chart

on:
  workflow_dispatch:
    inputs:
      chart:
        description: 'Chart name to release'
        required: true
        type: choice
        options:
          - demo-umbrella-chart
          - whoami
      version:
        description: 'Version bump type'
        required: true
        default: 'patch'
        type: choice
        options:
          - patch
          - minor
          - major

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
          token: ${{ secrets.GITHUB_TOKEN }}
          
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
          
      - name: Install Helm
        uses: azure/setup-helm@v3
        with:
          version: '3.12.0'
          
      - name: Install dependencies
        run: npm ci
        
      - name: Configure Git
        run: |
          git config user.name "github-actions[bot]"
          git config user.email "github-actions[bot]@users.noreply.github.com"
          
      - name: Release Chart
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        run: npm run release ${{ github.event.inputs.chart }} -- ${{ github.event.inputs.version }} --ci
```

## Troubleshooting

### No charts found
```bash
# List available charts
npm run list-charts

# Make sure Chart.yaml exists
ls -la <chart-name>/Chart.yaml
```

### Config not found
The script auto-generates configs inside the chart folder:
```bash
# Check if config exists
ls -la <chart-name>/.release-it.json

# Manually create one by copying from another chart
cp whoami/.release-it.json my-chart/.release-it.json
# Edit my-chart/.release-it.json to match your chart name
```

### GitHub release failed
Make sure `GITHUB_TOKEN` is set:
```bash
export GITHUB_TOKEN="your_token"
```

Or disable GitHub releases in `<chart-name>/.release-it.json`:
```json
"github": { "release": false }
```

### Relative path issues
Remember that release-it runs FROM WITHIN the chart directory, so:
- ✅ Use `Chart.yaml` (not `whoami/Chart.yaml`)
- ✅ Use `../dist/` for package output (not `dist/`)
- ✅ Use `.` for git path filtering (not the chart name)

## Best Practices

1. **Keep config in chart folder** - Each chart owns its configuration
2. **Use conventional commits** - Enables automatic versioning and changelog
3. **Scope commits to charts** - Use `feat(chart-name):` format
4. **Test before release** - Use `--dry-run` flag first
5. **Keep charts focused** - One chart per application/service
6. **Document breaking changes** - Use `BREAKING CHANGE:` in commit body
7. **Review changelogs** - Check `<chart-name>/CHANGELOG.md` after each release
8. **Use relative paths** - All paths in `.release-it.json` should be relative to the chart

## Resources

- [release-it documentation](https://github.com/release-it/release-it)
- [Conventional Commits](https://www.conventionalcommits.org/)
- [Semantic Versioning](https://semver.org/)
- [Helm Chart Versioning](https://helm.sh/docs/topics/charts/#charts-and-versioning)
- [@release-it/bumper plugin](https://github.com/release-it/bumper)
- [@release-it/conventional-changelog plugin](https://github.com/release-it/conventional-changelog)
