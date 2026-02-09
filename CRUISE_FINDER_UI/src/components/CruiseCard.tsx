/**
 * CruiseCard Component - Individual cruise display with enhanced styling
 */

"use client";

import { useState } from "react";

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

interface CruiseCardProps {
  cruise: Cruise;
}

export function CruiseCard({ cruise }: CruiseCardProps) {
  const [expanded, setExpanded] = useState(false);
  const [copied, setCopied] = useState(false);

  const getBudgetBadge = (price: number) => {
    if (price < 1000) return { label: "Budget-Friendly", color: "badge-success", emoji: "💚" };
    if (price < 2000) return { label: "Mid-Range", color: "badge-primary", emoji: "💙" };
    if (price < 3000) return { label: "Premium", color: "badge-warning", emoji: "💛" };
    return { label: "Luxury", color: "badge-danger", emoji: "💜" };
  };

  const getSeasonEmoji = (season: string) => {
    const emojis: Record<string, string> = {
      spring: "🌸",
      summer: "☀️",
      fall: "🍂",
      winter: "❄️"
    };
    return emojis[season.toLowerCase()] || "🌤️";
  };

  const badge = getBudgetBadge(cruise.price);

  return (
    <div className="group card-interactive card-elevated overflow-hidden transform hover:scale-105">
      {/* Header with gradient background */}
      <div className="relative bg-gradient-to-r from-blue-500 to-indigo-600 text-white p-6 pb-8 -m-6 mb-0 overflow-hidden">
        {/* Background pattern */}
        <div className="absolute inset-0 opacity-10">
          <div className="absolute top-0 right-0 w-40 h-40 bg-white rounded-full -mr-20 -mt-20"></div>
        </div>

        <div className="relative z-10">
          <div className="flex items-start justify-between mb-3">
            <div className="flex-1">
              <h3 className="font-bold text-xl leading-tight mb-2">
                {cruise.cruise_name}
              </h3>
              <div className="flex flex-wrap items-center gap-3 text-sm text-blue-100">
                <span className="flex items-center gap-1 bg-white/20 px-3 py-1 rounded-full">
                  📍 {cruise.destination}
                </span>
                <span className="flex items-center gap-1 bg-white/20 px-3 py-1 rounded-full">
                  {getSeasonEmoji(cruise.season)} {cruise.season.charAt(0).toUpperCase() + cruise.season.slice(1)}
                </span>
              </div>
            </div>
            {cruise.kids_friendly && (
              <div className="text-4xl animate-bounce" title="Family-Friendly">👨‍👩‍👧‍👦</div>
            )}
          </div>
        </div>
      </div>

      {/* Content */}
      <div className="p-6 space-y-4">
        {/* Price Section - Premium Design */}
        <div className="relative bg-gradient-to-br from-blue-50 to-indigo-50 p-6 rounded-xl border-2 border-blue-200">
          <div className="absolute -top-3 -right-3 text-3xl">{badge.emoji}</div>
          <div className="flex items-baseline gap-2 mb-3">
            <span className="text-4xl font-bold text-transparent bg-gradient-to-r from-blue-600 to-indigo-600 bg-clip-text">
              ${cruise.price.toLocaleString()}
            </span>
            <span className="text-slate-600 font-medium">/person</span>
          </div>
          <div className={`inline-block px-4 py-1.5 rounded-full text-sm font-bold ${badge.color}`}>
            {badge.label}
          </div>
        </div>

        {/* Family-Friendly Badge */}
        {cruise.kids_friendly && (
          <div className="bg-gradient-to-r from-green-50 to-emerald-50 border-l-4 border-green-500 p-4 rounded-lg">
            <p className="text-sm text-green-700 font-bold flex items-center gap-2">
              <span className="text-lg">✓</span>
              Perfect for families with children
            </p>
          </div>
        )}

        {/* Activities */}
        {cruise.kids_excursions && (
          <div>
            <p className="text-sm font-bold text-slate-700 mb-3 flex items-center gap-2">
              <span>🎯</span>
              Kids Activities
            </p>
            <div className="flex flex-wrap gap-2">
              {cruise.kids_excursions.split(",").map((activity, i) => (
                <span
                  key={i}
                  className="inline-block px-3 py-1.5 rounded-full text-xs font-semibold bg-blue-100 text-blue-800 hover:bg-blue-200 transition-colors border border-blue-200"
                >
                  {activity.trim()}
                </span>
              ))}
            </div>
          </div>
        )}

        {/* Onboard Activities */}
        <div>
          <p className="text-sm font-bold text-slate-700 mb-2 flex items-center gap-2">
            <span>🎪</span>
            Onboard Experience
          </p>
          <p className={`text-sm text-slate-600 leading-relaxed font-medium ${!expanded && "line-clamp-2"}`}>
            {cruise.onboard_activities}
          </p>
        </div>

        {/* Full Description */}
        {expanded && (
          <div className="bg-gradient-to-br from-slate-50 to-blue-50 border-l-4 border-slate-300 p-4 rounded-lg animate-fade-in">
            <p className="text-sm text-slate-700 leading-relaxed">
              {cruise.description}
            </p>
          </div>
        )}
      </div>

      {/* Action Buttons */}
      <div className="bg-slate-50 px-6 py-4 border-t-2 border-slate-100 flex gap-2 group-hover:bg-blue-50 transition-colors">
        <button
          onClick={() => setExpanded(!expanded)}
          className="flex-1 btn btn-primary rounded-lg font-semibold text-sm py-2.5"
        >
          {expanded ? "▲ Hide Details" : "▼ View Details"}
        </button>
        <button
          onClick={() => {
            navigator.clipboard.writeText(
              `${cruise.cruise_name} - ${cruise.destination} - $${cruise.price}/person`
            );
            setCopied(true);
            setTimeout(() => setCopied(false), 2000);
          }}
          className={`px-4 py-2.5 rounded-lg font-semibold transition-all text-sm ${
            copied
              ? "bg-green-500 text-white"
              : "bg-slate-200 text-slate-700 hover:bg-slate-300"
          }`}
        >
          {copied ? "✓" : "📋"}
        </button>
      </div>
    </div>
  );
}
