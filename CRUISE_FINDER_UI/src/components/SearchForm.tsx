/**
 * SearchForm Component - Dynamic search form based on search type
 */

"use client";

import { useState } from "react";

interface SearchFormProps {
  searchType: "keyword" | "budget" | "season";
  onSearch: (data: any) => void;
  loading: boolean;
}

export function SearchForm({ searchType, onSearch, loading }: SearchFormProps) {
  const [formData, setFormData] = useState({
    query: "",
    min_price: 500,
    max_price: 3000,
    destination: "",
    season: "summer",
    feature: "",
    kids_friendly: true,
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    onSearch(formData);
  };

  const handleChange = (
    e: React.ChangeEvent<
      HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement
    >
  ) => {
    const { name, value, type } = e.target;
    setFormData((prev) => ({
      ...prev,
      [name]:
        type === "checkbox" ? (e.target as HTMLInputElement).checked : value,
    }));
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-6">
      {searchType === "keyword" && (
        <>
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-2">
              What are you looking for?
            </label>
            <textarea
              name="query"
              value={formData.query}
              onChange={handleChange}
              placeholder="e.g., 'Caribbean cruises with water activities' or 'kids clubs and snorkeling'"
              className="w-full px-4 py-3 rounded-lg border border-gray-300 focus:ring-2 focus:ring-blue-500 focus:border-transparent resize-none"
              rows={3}
              required
            />
          </div>

          <div className="flex items-center gap-3">
            <input
              type="checkbox"
              id="kids_friendly"
              name="kids_friendly"
              checked={formData.kids_friendly}
              onChange={handleChange}
              className="w-5 h-5 rounded border-gray-300 cursor-pointer"
            />
            <label htmlFor="kids_friendly" className="text-gray-700 font-medium">
              Family-Friendly Cruises Only
            </label>
          </div>
        </>
      )}

      {searchType === "budget" && (
        <>
          <div className="grid sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-2">
                Minimum Price (per person)
              </label>
              <div className="flex items-center gap-2">
                <span className="text-gray-600">$</span>
                <input
                  type="number"
                  name="min_price"
                  value={formData.min_price}
                  onChange={handleChange}
                  min="0"
                  step="100"
                  className="flex-1"
                />
              </div>
            </div>

            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-2">
                Maximum Price (per person)
              </label>
              <div className="flex items-center gap-2">
                <span className="text-gray-600">$</span>
                <input
                  type="number"
                  name="max_price"
                  value={formData.max_price}
                  onChange={handleChange}
                  min="0"
                  step="100"
                  className="flex-1"
                />
              </div>
            </div>
          </div>

          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-2">
              Destination (Optional)
            </label>
            <input
              type="text"
              name="destination"
              value={formData.destination}
              onChange={handleChange}
              placeholder="e.g., Caribbean, Mediterranean, Alaska"
            />
          </div>
        </>
      )}

      {searchType === "season" && (
        <>
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-2">
              Season
            </label>
            <select
              name="season"
              value={formData.season}
              onChange={handleChange}
              className="w-full"
            >
              <option value="spring">🌸 Spring</option>
              <option value="summer">☀️ Summer</option>
              <option value="fall">🍂 Fall</option>
              <option value="winter">❄️ Winter</option>
            </select>
          </div>

          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-2">
              Feature (Optional)
            </label>
            <input
              type="text"
              name="feature"
              value={formData.feature}
              onChange={handleChange}
              placeholder="e.g., water activities, kids clubs, snorkeling"
            />
          </div>
        </>
      )}

      {/* Submit Button */}
      <button
        type="submit"
        disabled={
          loading || (searchType === "keyword" && !formData.query.trim())
        }
        className="w-full btn-primary text-lg font-semibold py-3 disabled:opacity-50 disabled:cursor-not-allowed flex items-center justify-center gap-2"
      >
        {loading ? (
          <>
            <span className="inline-block animate-spin">⚙️</span>
            Searching...
          </>
        ) : (
          <>
            <span>🔍</span>
            Search Cruises
          </>
        )}
      </button>

      {/* Info Box */}
      <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 text-sm text-blue-800">
        <p className="font-semibold mb-1">💡 How it works:</p>
        <p>
          This search uses OpenSearch hybrid search combining BM25 keyword
          matching with semantic vector embeddings for the best results.
        </p>
      </div>
    </form>
  );
}
