/**
 * Main Page - Cruise Search Interface
 */

"use client";

import { useState } from "react";
import { SearchForm } from "@/components/SearchForm";
import { CruiseResults } from "@/components/CruiseResults";
import { RecommendationPanel } from "@/components/RecommendationPanel";

export default function Home() {
  const [results, setResults] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [searchType, setSearchType] = useState<"keyword" | "budget" | "season">(
    "keyword"
  );
  const [showRecommendation, setShowRecommendation] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSearch = async (data: any) => {
    setLoading(true);
    setError(null);
    try {
      let endpoint = `/api/search/${searchType}`;
      const params = new URLSearchParams();

      if (searchType === "keyword") {
        params.append("query", data.query);
        params.append("kids_friendly", data.kids_friendly ? "true" : "false");
      } else if (searchType === "budget") {
        params.append("min_price", data.min_price);
        params.append("max_price", data.max_price);
        if (data.destination) params.append("destination", data.destination);
      } else if (searchType === "season") {
        params.append("season", data.season);
        if (data.feature) params.append("feature", data.feature);
      }

      const response = await fetch(`${endpoint}?${params}`);
      const result = await response.json();

      if (result.success) {
        setResults(result.results);
        setShowRecommendation(false);
        if (result.results.length === 0) {
          setError("No cruises found. Try different search criteria.");
        }
      } else {
        setError(result.error || "Search failed. Please try again.");
      }
    } catch (error) {
      console.error("Search failed:", error);
      setError("Connection error. Please check if the API server is running.");
      setResults([]);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-slate-50 via-blue-50 to-indigo-50">
      <div className="space-y-0">
        {/* Hero Section */}
        <div className="relative overflow-hidden bg-gradient-to-r from-blue-600 via-indigo-600 to-purple-600 text-white py-20 px-4 sm:py-28">
          {/* Animated background elements */}
          <div className="absolute top-0 right-0 -mt-24 -mr-24 w-96 h-96 bg-white opacity-5 rounded-full blur-3xl animate-float"></div>
          <div className="absolute bottom-0 left-0 -mb-32 -ml-32 w-80 h-80 bg-white opacity-5 rounded-full blur-3xl animate-float" style={{animationDelay: "1s"}}></div>
          
          <div className="relative max-w-5xl mx-auto text-center z-10">
            <div className="mb-6 inline-flex items-center gap-2 bg-white/10 backdrop-blur-sm border border-white/20 rounded-full px-4 py-2 animate-fade-in">
              <span className="text-2xl">🌊</span>
              <span className="text-sm font-semibold text-white/90">AI-Powered Cruise Discovery</span>
            </div>
            
            <h1 className="text-5xl sm:text-6xl lg:text-7xl font-bold mb-6 leading-tight animate-fade-in">
              Find Your Perfect <span className="text-blue-200">Family Cruise</span>
            </h1>
            
            <p className="text-xl sm:text-2xl text-blue-100 mb-8 max-w-3xl mx-auto animate-fade-in-delay-1">
              Discover amazing cruises powered by advanced AI matching, semantic search, and OpenAI recommendations
            </p>

            <div className="flex flex-wrap gap-3 justify-center animate-fade-in-delay-2">
              <div className="flex items-center gap-2 text-blue-100 text-sm">
                <span>✓</span>
                <span>Smart Search</span>
              </div>
              <div className="flex items-center gap-2 text-blue-100 text-sm">
                <span>✓</span>
                <span>AI Recommendations</span>
              </div>
              <div className="flex items-center gap-2 text-blue-100 text-sm">
                <span>✓</span>
                <span>Family-Friendly</span>
              </div>
            </div>
          </div>
        </div>

        {/* Main Content */}
        <div className="container-custom py-12 space-y-8">
          {/* Search Type Tabs */}
          <div className="mb-12">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              {[
                { 
                  type: "keyword", 
                  label: "🔍 Keywords", 
                  desc: "Destinations & Activities",
                  icon: "🎯"
                },
                { 
                  type: "budget", 
                  label: "💰 Budget", 
                  desc: "Price Range",
                  icon: "💎"
                },
                { 
                  type: "season", 
                  label: "🌤️ Season", 
                  desc: "Travel Time",
                  icon: "🗓️"
                },
              ].map(({ type, label, desc, icon }) => (
                <button
                  key={type}
                  onClick={() => setSearchType(type as any)}
                  className={`group relative p-6 rounded-2xl font-medium transition-all transform hover:scale-105 ${
                    searchType === type
                      ? "bg-gradient-to-br from-blue-600 to-indigo-600 text-white shadow-2xl border-0"
                      : "bg-white text-slate-700 border-2 border-slate-200 hover:border-blue-400 hover:shadow-lg hover:bg-blue-50"
                  }`}
                >
                  <div className="text-3xl mb-2">{icon}</div>
                  <div className="font-bold text-lg">{label}</div>
                  <div className={`text-sm mt-2 ${searchType === type ? "text-blue-100" : "text-slate-500"}`}>
                    {desc}
                  </div>
                  {searchType === type && (
                    <div className="absolute top-0 right-0 w-2 h-2 bg-green-400 rounded-full animate-pulse"></div>
                  )}
                </button>
              ))}
            </div>
          </div>

          {/* Search Form */}
          <div className="bg-white rounded-3xl shadow-2xl p-8 border border-slate-100 card-elevated animate-fade-in">
            <div className="mb-6">
              <h2 className="text-2xl font-bold text-slate-900">Search Cruises</h2>
              <p className="text-slate-600 mt-1">Find your ideal vacation with our advanced search</p>
            </div>
            <SearchForm
              searchType={searchType}
              onSearch={handleSearch}
              loading={loading}
            />
          </div>

          {/* Error Message */}
          {error && (
            <div className="alert-error animate-fade-in">
              <div className="text-2xl">⚠️</div>
              <div>
                <p className="font-bold mb-1">Search Error</p>
                <p className="text-sm">{error}</p>
              </div>
            </div>
          )}

          {/* Loading State */}
          {loading && (
            <div className="space-y-6 animate-fade-in">
              <div className="h-16 skeleton rounded-2xl"></div>
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                {[...Array(6)].map((_, i) => (
                  <div key={i} className="h-64 skeleton rounded-2xl"></div>
                ))}
              </div>
            </div>
          )}

          {/* Results Grid */}
          {!loading && results.length > 0 && (
            <div className="space-y-8 animate-fade-in">
              {/* Results Header */}
              <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-6 bg-gradient-to-r from-blue-50 to-indigo-50 p-8 rounded-2xl border-2 border-blue-100">
                <div>
                  <h2 className="text-4xl font-bold text-slate-900 mb-2">
                    {results.length} Cruises Found
                  </h2>
                  <p className="text-slate-600">Sorted by relevance and best match</p>
                </div>
                <button
                  onClick={() => setShowRecommendation(!showRecommendation)}
                  className={`btn whitespace-nowrap ${
                    showRecommendation
                      ? "bg-orange-600 text-white hover:bg-orange-700 hover:shadow-lg"
                      : "bg-blue-600 text-white hover:bg-blue-700 hover:shadow-lg"
                  }`}
                >
                  {showRecommendation ? "✓ AI Tips Active" : "💡 Get AI Tips"}
                </button>
              </div>

              {/* AI Recommendations */}
              {showRecommendation && (
                <div className="animate-slide-in">
                  <RecommendationPanel results={results} />
                </div>
              )}

              {/* Cruise Results Grid */}
              <CruiseResults
                results={results}
                loading={loading}
              />
            </div>
          )}

          {/* Empty State */}
          {!loading && results.length === 0 && !error && (
            <div className="text-center py-24 animate-fade-in">
              <div className="text-8xl mb-8 animate-float">🚢</div>
              
              <h3 className="text-4xl font-bold text-slate-900 mb-4">
                Ready to Explore?
              </h3>
              
              <p className="text-xl text-slate-600 mb-16 max-w-2xl mx-auto">
                Use our intelligent search tools powered by AI to find the perfect family-friendly cruise for your next adventure
              </p>

              {/* Feature Cards */}
              <div className="grid sm:grid-cols-3 gap-8 max-w-5xl mx-auto">
                {[
                  {
                    icon: "🎯",
                    title: "Smart Keywords",
                    desc: "Search by destination, activities, or interests",
                    examples: ["Caribbean", "Snorkeling", "Kids Clubs", "Mediterranean"]
                  },
                  {
                    icon: "💰",
                    title: "Budget Matching",
                    desc: "Find cruises within your price range",
                    examples: ["$500-$1500", "$2000-$5000", "Luxury Options"]
                  },
                  {
                    icon: "📅",
                    title: "Season Selection",
                    desc: "Choose your ideal travel time",
                    examples: ["Spring Break", "Summer", "Winter Holidays"]
                  },
                ].map((feature) => (
                  <div 
                    key={feature.title} 
                    className="card-interactive group p-8 bg-white hover:shadow-2xl hover:border-blue-300"
                  >
                    <div className="text-6xl mb-4 group-hover:scale-110 transition-transform">{feature.icon}</div>
                    <h4 className="text-2xl font-bold text-slate-900 mb-3">{feature.title}</h4>
                    <p className="text-slate-600 mb-6">{feature.desc}</p>
                    <div className="flex flex-wrap gap-2 justify-center">
                      {feature.examples.map((ex) => (
                        <span 
                          key={ex} 
                          className="text-xs font-semibold bg-blue-100 text-blue-700 px-3 py-1.5 rounded-full hover:bg-blue-200"
                        >
                          {ex}
                        </span>
                      ))}
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Footer */}
      <footer className="bg-gradient-to-r from-slate-900 to-slate-800 text-slate-300 text-center py-12 mt-20 border-t border-slate-700">
        <div className="container-custom">
          <div className="flex flex-col md:flex-row justify-center items-center gap-8 mb-8">
            <div className="flex items-center gap-2">
              <span className="text-2xl">🔍</span>
              <span className="font-semibold">OpenSearch</span>
            </div>
            <div className="hidden md:block text-slate-600">•</div>
            <div className="flex items-center gap-2">
              <span className="text-2xl">🤖</span>
              <span className="font-semibold">OpenAI GPT-4o</span>
            </div>
            <div className="hidden md:block text-slate-600">•</div>
            <div className="flex items-center gap-2">
              <span className="text-2xl">✨</span>
              <span className="font-semibold">RAG Technology</span>
            </div>
          </div>
          <p className="text-sm text-slate-400">
            Built with Next.js, TypeScript, Tailwind CSS • Powered by semantic search and AI
          </p>
        </div>
      </footer>
    </div>
  );
}
