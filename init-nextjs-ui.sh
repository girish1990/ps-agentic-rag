#!/bin/bash
# Initialize Next.js Cruise Finder App
# This script creates a new Next.js project with API routes connecting to the Python RAG backend

set -e

PROJECT_NAME="cruise-finder-ui"
PROJECT_PATH="/Users/girnatas0/learning/WS/genAI/ps-agentic-rag/${PROJECT_NAME}"

echo "🚀 Creating Next.js Cruise Finder UI..."
echo "📁 Project path: ${PROJECT_PATH}"

# Create project directory
mkdir -p "${PROJECT_PATH}"
cd "${PROJECT_PATH}"

# Initialize Next.js with App Router
echo "📦 Setting up Next.js with TypeScript..."
cat > package.json << 'EOF'
{
  "name": "cruise-finder-ui",
  "version": "1.0.0",
  "description": "Next.js UI for RAG-powered cruise recommendation system",
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "next": "^14.0.0",
    "react": "^18.0.0",
    "react-dom": "^18.0.0",
    "axios": "^1.6.0",
    "zustand": "^4.4.0"
  },
  "devDependencies": {
    "typescript": "^5.0.0",
    "@types/node": "^20.0.0",
    "@types/react": "^18.0.0",
    "@types/react-dom": "^18.0.0",
    "tailwindcss": "^3.0.0",
    "postcss": "^8.0.0",
    "autoprefixer": "^10.0.0"
  }
}
EOF

# Create tsconfig
cat > tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "esModuleInterop": true,
    "allowSyntheticDefaultImports": true,
    "strict": true,
    "resolveJsonModule": true,
    "jsx": "react-jsx",
    "baseUrl": ".",
    "paths": {
      "@/*": ["./src/*"]
    }
  },
  "include": ["next.config.ts", "src"],
  "exclude": ["node_modules"]
}
EOF

# Create next.config
cat > next.config.ts << 'EOF'
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  reactStrictMode: true,
  rewrites: async () => {
    return [
      {
        source: "/api/:path*",
        destination: "http://localhost:5000/:path*",
      },
    ];
  },
};

export default nextConfig;
EOF

# Create .env.local
cat > .env.local << 'EOF'
NEXT_PUBLIC_API_URL=http://localhost:5000
NEXT_PUBLIC_API_TIMEOUT=30000
EOF

# Create directory structure
mkdir -p src/app src/components src/hooks src/types src/lib

echo "✅ Next.js project initialized"
echo ""
echo "📋 Next Steps:"
echo "  1. cd ${PROJECT_PATH}"
echo "  2. npm install"
echo "  3. npm run dev (starts on http://localhost:3000)"
echo ""
echo "Make sure the Python backend is running:"
echo "  cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation"
echo "  python api_server.py (we'll create this)"
