import { defineCollection } from 'astro:content';
import { z } from 'astro/zod';
import { glob } from 'astro/loaders';

const docs = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/docs' }),
  schema: z.object({
    title: z.string(),
    description: z.string(),
    section: z.enum(['Getting started', 'Using MaazDB', 'Architecture', 'SDKs']),
    order: z.number().int().nonnegative(),
    category: z.enum(['descriptive', 'procedural', 'reference', 'mixed']),
  }),
});

export const collections = { docs };