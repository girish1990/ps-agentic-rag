/**
 * Cruise Finder Next.js Application
 * 
 * Complete full-stack UI for RAG-powered cruise recommendations
 * 
 * To get started:
 * 1. cd cruise-finder-ui
 * 2. npm install
 * 3. npm run dev
 * 
 * Make sure the Python backend is running:
 * python api_server.py (from cruise-recommendation directory)
 */

import type { Metadata } from "next";
import { Providers } from "./providers";
import "./globals.css";

export const metadata: Metadata = {
  title: "Cruise Finder - AI-Powered Recommendations",
  description: "Find your perfect family cruise using AI-powered recommendations",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body className="bg-gradient-to-br from-blue-50 to-cyan-50">
        <Providers>
          <div className="min-h-screen">
            {/* Header */}
            <header className="sticky top-0 z-50 bg-white shadow-sm border-b border-blue-100">
              <nav className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4 flex items-center justify-between">
                <div className="flex items-center gap-2">
                  <div className="text-2xl">🚢</div>
                  <h1 className="text-2xl font-bold text-blue-600">Cruise Finder</h1>
                  <span className="text-xs font-semibold px-2 py-1 rounded-full bg-blue-100 text-blue-700">
                    AI-Powered
                  </span>
                </div>
                <p className="text-sm text-gray-600">
                  Find your perfect family cruise powered by RAG AI
                </p>
              </nav>
            </header>

            {/* Main Content */}
            <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
              {children}
            </main>

            {/* Footer */}
            <footer className="border-t border-blue-100 bg-white mt-12">
              <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6 text-center text-sm text-gray-600">
                <p>🤖 Powered by OpenSearch Hybrid Search + OpenAI GPT-4o</p>
                <p className="mt-1 text-xs text-gray-500">
                  Combining BM25 keyword matching with semantic vector search
                </p>
              </div>
            </footer>
          </div>
        </Providers>
      </body>
    </html>
  );
}
