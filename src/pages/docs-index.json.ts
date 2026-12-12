import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';

export const prerender = true;

interface SearchDoc {
  slug: string;
  title: string;
  description: string;
  headings: string[];
  body: string;
}

const stripMarkdown = (md: string): string =>
  md
    .replace(/```[\s\S]*?```/g, ' ')
    .replace(/`([^`]+)`/g, '$1')
    .replace(/^#{1,6}\s+/gm, '')
    .replace(/\*\*(.+?)\*\*/g, '$1')
    .replace(/\*(.+?)\*/g, '$1')
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();

export const GET: APIRoute = async () => {
  const docs = await getCollection('docs');
  const sorted = [...docs].sort((a, b) => a.data.order - b.data.order);

  const index: SearchDoc[] = sorted.map((d) => {
    const rawBody = typeof d.body === 'string' ? d.body : '';
    const headings = Array.from(rawBody.matchAll(/^(#{2,3})\s+(.+)$/gm))
      .map((m) => m[2].trim())
      .filter((h) => h.length > 0);
    return {
      slug: d.id,
      title: d.data.title,
      description: d.data.description,
      headings,
      body: stripMarkdown(rawBody),
    };
  });

  return new Response(JSON.stringify(index), {
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
};