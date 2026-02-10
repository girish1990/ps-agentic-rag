"""
News Fetching Tools for AgentCore
Handles fetching latest news from various sources without authentication
"""

import re
import json
import xml.etree.ElementTree as ET
from datetime import datetime
from typing import Any
from urllib.parse import urlencode

import requests
from bs4 import BeautifulSoup

# News API endpoints and tools
NEWS_SOURCES = {
    "bbc": "http://feeds.bbc.co.uk/news/rss.xml",
    "reuters": "https://www.reuters.com/finance/",
    "hn": "https://news.ycombinator.com/",
    "tech": "https://techcrunch.com/feed/",
    "medium": "https://medium.com/feed/",
}


def fetch_news_from_rss(feed_url: str, max_items: int = 5) -> dict:
    """
    Fetch news from RSS feed using standard library XML parsing
    
    Args:
        feed_url: URL to RSS feed
        max_items: Maximum number of items to fetch
        
    Returns:
        Dictionary with news articles
    """
    try:
        headers = {
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
        }
        
        response = requests.get(feed_url, headers=headers, timeout=10)
        response.raise_for_status()
        
        root = ET.fromstring(response.content)
        
        # Handle both RSS and Atom feeds
        items = []
        
        # RSS items
        for item in root.findall(".//item")[:max_items]:
            title = item.find("title")
            link = item.find("link")
            pub_date = item.find("pubDate")
            description = item.find("description")
            
            article = {
                "title": title.text if title is not None and title.text else "N/A",
                "link": link.text if link is not None and link.text else "N/A",
                "published": pub_date.text if pub_date is not None and pub_date.text else datetime.now().isoformat(),
                "summary": (description.text[:200] if description is not None and description.text else "N/A"),
                "source": "RSS Feed",
            }
            items.append(article)
        
        # Atom entries if no items found
        if not items:
            for entry in root.findall("{http://www.w3.org/2005/Atom}entry")[:max_items]:
                title = entry.find("{http://www.w3.org/2005/Atom}title")
                link = entry.find("{http://www.w3.org/2005/Atom}link")
                updated = entry.find("{http://www.w3.org/2005/Atom}updated")
                summary = entry.find("{http://www.w3.org/2005/Atom}summary")
                
                href = link.get("href") if link is not None else "N/A"
                
                article = {
                    "title": title.text if title is not None and title.text else "N/A",
                    "link": href,
                    "published": updated.text if updated is not None and updated.text else datetime.now().isoformat(),
                    "summary": (summary.text[:200] if summary is not None and summary.text else "N/A"),
                    "source": "RSS Feed",
                }
                items.append(article)
        
        return {
            "status": "success",
            "source": "RSS Feed",
            "articles": items,
            "count": len(items),
        }
    except Exception as e:
        return {
            "status": "error",
            "error": str(e),
            "source": "RSS Feed",
        }


def fetch_hackernews_top(max_items: int = 5) -> dict:
    """
    Fetch top stories from Hacker News
    
    Args:
        max_items: Maximum number of items to fetch
        
    Returns:
        Dictionary with news articles
    """
    try:
        headers = {
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
        }
        
        response = requests.get("https://news.ycombinator.com/", headers=headers, timeout=10)
        response.raise_for_status()
        
        soup = BeautifulSoup(response.content, "html.parser")
        articles = []
        
        story_rows = soup.find_all("tr", class_="athing")[:max_items]
        
        for story in story_rows:
            title_cell = story.find("span", class_="titleline")
            if not title_cell:
                continue
                
            title = title_cell.get_text(strip=True)
            link = title_cell.find("a")
            link_href = link.get("href", "#") if link else "#"
            
            article = {
                "title": title,
                "link": link_href if link_href.startswith("http") else f"https://news.ycombinator.com/{link_href}",
                "source": "Hacker News",
                "published": datetime.now().isoformat(),
            }
            articles.append(article)
        
        return {
            "status": "success",
            "source": "Hacker News",
            "articles": articles,
            "count": len(articles),
        }
    except Exception as e:
        return {
            "status": "error",
            "error": str(e),
            "source": "Hacker News",
        }


def fetch_google_news(query: str = "top stories", max_items: int = 10) -> dict:
    """
    Fetch news from Google News (via RSS feed)
    
    Args:
        query: Search query or topic
        max_items: Maximum number of items to fetch
        
    Returns:
        Dictionary with news articles
    """
    try:
        # Google News RSS feed
        feed_url = f"https://news.google.com/rss/search?q={query}&ceid=US:en&hl=en-US&gl=US"
        
        headers = {
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
        }
        
        response = requests.get(feed_url, headers=headers, timeout=10)
        response.raise_for_status()
        
        root = ET.fromstring(response.content)
        articles = []
        
        for item in root.findall(".//item")[:max_items]:
            title = item.find("title")
            link = item.find("link")
            pub_date = item.find("pubDate")
            description = item.find("description")
            
            article = {
                "title": title.text if title is not None and title.text else "N/A",
                "link": link.text if link is not None and link.text else "N/A",
                "published": pub_date.text if pub_date is not None and pub_date.text else datetime.now().isoformat(),
                "summary": (description.text[:200] if description is not None and description.text else "N/A"),
                "source": "Google News",
            }
            articles.append(article)
        
        return {
            "status": "success",
            "source": "Google News",
            "query": query,
            "articles": articles,
            "count": len(articles),
        }
    except Exception as e:
        return {
            "status": "error",
            "error": str(e),
            "source": "Google News",
            "query": query,
        }


def get_news_by_category(category: str = "business", max_items: int = 5) -> dict:
    """
    Get news by category using multiple sources
    
    Args:
        category: News category (business, tech, general, health, science)
        max_items: Maximum items per source
        
    Returns:
        Dictionary with aggregated news
    """
    results = {
        "status": "success",
        "category": category,
        "sources": [],
        "total_articles": 0,
    }
    
    # Try to fetch from Google News with category
    google_result = fetch_google_news(query=category, max_items=max_items)
    if google_result["status"] == "success":
        results["sources"].append(google_result)
        results["total_articles"] += google_result.get("count", 0)
    
    # Try Hacker News for tech category
    if category.lower() == "tech":
        hn_result = fetch_hackernews_top(max_items=max_items)
        if hn_result["status"] == "success":
            results["sources"].append(hn_result)
            results["total_articles"] += hn_result.get("count", 0)
    
    return results


# Tool definitions for AgentCore
TOOLS = [
    {
        "name": "fetch_google_news",
        "description": "Fetches the latest news from Google News RSS feed",
        "input_schema": {
            "type": "object",
            "properties": {
                "query": {
                    "type": "string",
                    "description": "Search query or topic (e.g., 'top stories', 'technology', 'business')",
                },
                "max_items": {
                    "type": "integer",
                    "description": "Maximum number of articles to fetch (default: 10)",
                },
            },
            "required": ["query"],
        },
    },
    {
        "name": "fetch_hackernews_top",
        "description": "Fetches top stories from Hacker News",
        "input_schema": {
            "type": "object",
            "properties": {
                "max_items": {
                    "type": "integer",
                    "description": "Maximum number of stories to fetch (default: 5)",
                },
            },
            "required": [],
        },
    },
    {
        "name": "get_news_by_category",
        "description": "Fetches news by category from multiple sources",
        "input_schema": {
            "type": "object",
            "properties": {
                "category": {
                    "type": "string",
                    "description": "News category (tech, business, general, health, science)",
                },
                "max_items": {
                    "type": "integer",
                    "description": "Maximum items per source (default: 5)",
                },
            },
            "required": ["category"],
        },
    },
    {
        "name": "fetch_news_from_rss",
        "description": "Fetches news from a custom RSS feed URL",
        "input_schema": {
            "type": "object",
            "properties": {
                "feed_url": {
                    "type": "string",
                    "description": "URL to the RSS feed",
                },
                "max_items": {
                    "type": "integer",
                    "description": "Maximum number of items to fetch (default: 5)",
                },
            },
            "required": ["feed_url"],
        },
    },
]


def process_tool_call(tool_name: str, tool_input: dict) -> dict:
    """
    Process tool calls from the agent
    
    Args:
        tool_name: Name of the tool to execute
        tool_input: Input parameters for the tool
        
    Returns:
        Tool result
    """
    if tool_name == "fetch_google_news":
        return fetch_google_news(
            query=tool_input.get("query", "top stories"),
            max_items=tool_input.get("max_items", 10),
        )
    elif tool_name == "fetch_hackernews_top":
        return fetch_hackernews_top(max_items=tool_input.get("max_items", 5))
    elif tool_name == "get_news_by_category":
        return get_news_by_category(
            category=tool_input.get("category", "general"),
            max_items=tool_input.get("max_items", 5),
        )
    elif tool_name == "fetch_news_from_rss":
        return fetch_news_from_rss(
            feed_url=tool_input.get("feed_url", ""),
            max_items=tool_input.get("max_items", 5),
        )
    else:
        return {"status": "error", "error": f"Unknown tool: {tool_name}"}
