/**
 * RecommendationPanel Component - AI-powered recommendations
 */

"use client";

import { useState, useEffect } from "react";

interface Cruise {
  cruise_name: string;
  destination: string;
  price: number;
  season: string;
  kids_friendly: boolean;
  kids_excursions: string;
  onboard_activities: string;
  description: string;
}

interface RecommendationPanelProps {
  results: Cruise[];
}

export function RecommendationPanel({ results }: RecommendationPanelProps) {
  const [recommendation, setRecommendation] = useState<string>("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const getRecommendation = async () => {
      try {
        const query = results
          .slice(0, 3)
          .map((r) => r.cruise_name)
          .join(", ");

        const response = await fetch("/api/recommend", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ query }),
        });

        const data = await response.json();
        if (data.success) {
          setRecommendation(data.recommendation);
        }
      } catch (error) {
        console.error("Failed to get recommendation:", error);
        setRecommendation(
          "Based on your search results, these are the top family-friendly cruises matching your criteria."
        );
      } finally {
        setLoading(false);
      }
    };

    getRecommendation();
  }, [results]);

  return (
    <div className="bg-gradient-to-r from-blue-50 to-cyan-50 border-2 border-blue-200 rounded-xl p-6">
      <div className="flex items-start gap-3">
        <div className="text-3xl">🤖</div>
        <div className="flex-1">
          <h3 className="font-bold text-lg text-gray-900 mb-2">
            AI Recommendation
          </h3>
          {loading ? (
            <div className="space-y-2">
              <div className="h-4 bg-blue-200 rounded w-full animate-pulse"></div>
              <div className="h-4 bg-blue-200 rounded w-5/6 animate-pulse"></div>
            </div>
          ) : (
            <p className="text-gray-700 leading-relaxed">
              {recommendation}
            </p>
          )}

          {!loading && (
            <div className="mt-4 p-3 bg-blue-100 rounded-lg text-sm text-blue-800">
              <p className="font-semibold mb-1">🎯 Why these recommendations?</p>
              <ul className="list-disc list-inside space-y-1 text-xs">
                <li>Combined BM25 keyword matching with semantic search</li>
                <li>Ranked by relevance to your family's preferences</li>
                <li>Filtered for best value and amenities</li>
              </ul>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
