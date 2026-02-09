/**
 * CruiseResults Component - Display cruise search results
 */

"use client";

import { CruiseCard } from "./CruiseCard";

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

interface CruiseResultsProps {
  results: Cruise[];
  loading: boolean;
}

export function CruiseResults({ results, loading }: CruiseResultsProps) {
  if (loading) {
    return (
      <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-6">
        {[1, 2, 3, 4, 5, 6].map((i) => (
          <div key={i} className="cruise-card animate-pulse">
            <div className="h-4 bg-gray-200 rounded mb-4 w-3/4"></div>
            <div className="h-4 bg-gray-200 rounded mb-2 w-1/2"></div>
            <div className="h-4 bg-gray-200 rounded mb-4 w-2/3"></div>
            <div className="h-20 bg-gray-200 rounded"></div>
          </div>
        ))}
      </div>
    );
  }

  if (results.length === 0) {
    return (
      <div className="text-center py-12">
        <div className="text-5xl mb-4">😢</div>
        <h3 className="text-xl font-semibold text-gray-900 mb-2">
          No cruises found
        </h3>
        <p className="text-gray-600">
          Try adjusting your search criteria or price range
        </p>
      </div>
    );
  }

  return (
    <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-6">
      {results.map((cruise, index) => (
        <CruiseCard key={index} cruise={cruise} />
      ))}
    </div>
  );
}
