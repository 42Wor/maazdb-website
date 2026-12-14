import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';

export const GET: APIRoute = async () => {
  const docs = (await getCollection('docs')).sort((a, b) => a.data.order - b.data.order);

  const items = docs.map((doc) => {
    const headingMatches = (doc.body ?? '').match(/^#{2,3}\s+.+$/gm) ?? [];
    const headings = headingMatches
      .map((h) => h.replace(/^#{2,3}\s+/, '').trim())
      .join(' · ');

    return {
      id: doc.id,
      title: doc.data.title,
      description: doc.data.description,
      section: doc.data.section,
      href: `/docs/${doc.id}/`,
      headings,
    };
  });

  return new Response(JSON.stringify(items), {
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
};