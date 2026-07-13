#!/bin/bash
set -e

PROJECT_DIR="/nfs/100166386/temp/abbydora"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$SCRIPT_DIR"
DEPLOY_ZIP="$OUTPUT_DIR/abbydora-deploy.zip"

echo "========================================"
echo " AbbyDora Deploy Package Builder"
echo "========================================"

# Ensure build exists
if [ ! -d "$PROJECT_DIR/.next" ]; then
    echo "Error: Build output not found. Please run 'next build' first."
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

# Create temp staging directory
STAGING_DIR=$(mktemp -d)
trap "rm -rf $STAGING_DIR" EXIT

echo "Staging deployable files..."

# Copy essential files
cp -r "$PROJECT_DIR/.next" "$STAGING_DIR/"
cp -r "$PROJECT_DIR/public" "$STAGING_DIR/" 2>/dev/null || true
cp -r "$PROJECT_DIR/prisma" "$STAGING_DIR/"
cp "$PROJECT_DIR/package.json" "$STAGING_DIR/"
cp "$PROJECT_DIR/next.config.ts" "$STAGING_DIR/" 2>/dev/null || cp "$PROJECT_DIR/next.config.js" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/.env" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/.env.local" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/.env.production" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/tsconfig.json" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/tailwind.config.ts" "$STAGING_DIR/" 2>/dev/null || cp "$PROJECT_DIR/tailwind.config.js" "$STAGING_DIR/" 2>/dev/null || true
cp "$PROJECT_DIR/postcss.config.js" "$STAGING_DIR/" 2>/dev/null || true

# Create a startup script
cat > "$STAGING_DIR/start.sh" << 'EOF'
#!/bin/bash
set -e

echo "Installing dependencies..."
npm install --production

echo "Generating Prisma client..."
npx prisma generate

echo "Starting AbbyDora..."
npm start
EOF
chmod +x "$STAGING_DIR/start.sh"

# Create a README for deployment
cat > "$STAGING_DIR/README.md" << 'EOF'
# AbbyDora - Deploy Package

## Quick Start

1. Extract this archive on your server.
2. Run `bash start.sh` or:
   - `npm install --production`
   - `npx prisma generate`
   - `npm start`
3. The application will be available on the configured port (default: 3000).

## Environment

Ensure your `.env` file contains the required variables:
- `DATABASE_URL` — SQLite database path (e.g., `file:./prisma/dev.db`)
- `NEXTAUTH_SECRET` — Secret for NextAuth.js
- `NEXTAUTH_URL` — Public URL of your deployment

## Database

The SQLite database is included in `prisma/dev.db`. You can seed it by visiting `/api/seed` once the app is running.
EOF

# Build the zip
echo "Creating deploy package..."
rm -f "$DEPLOY_ZIP"
(cd "$STAGING_DIR" && zip -r "$DEPLOY_ZIP" . -x "*.log" -x "*.tmp" -x ".DS_Store" -x "Thumbs.db")

echo ""
echo "========================================"
echo " Deploy package created successfully!"
echo "========================================"
echo ""
echo "Location: $DEPLOY_ZIP"
echo "Size:     $(du -h "$DEPLOY_ZIP" | cut -f1)"
echo ""
echo "To deploy:"
echo "  1. Copy $DEPLOY_ZIP to your server."
echo "  2. Unzip and run 'bash start.sh' inside the folder."
echo ""
