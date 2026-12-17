import { describe, expect, test } from "bun:test";

import { defaultImage, site, siteTitle } from "../site.config.mjs";

import { pageHead } from "../src/lib/seo";

/** Each meta tag's content, keyed like TanStack dedupes them. */
function metaByKey(meta: ReturnType<typeof pageHead>["meta"]) {
  return Object.fromEntries(
    meta.flatMap((m) =>
      "content" in m ? [[m.property ?? m.name, m.content]] : [],
    ),
  );
}

describe("pageHead", () => {
  test("gives share previews the page's title and description", () => {
    const meta = metaByKey(
      pageHead({ title: "A post", description: "What it covers." }).meta,
    );
    expect(meta["og:title"]).toBe(`A post | ${siteTitle}`);
    expect(meta["description"]).toBe("What it covers.");
    expect(meta["og:description"]).toBe("What it covers.");
  });

  test("leaves out the description tags when there is none", () => {
    const meta = metaByKey(pageHead({ title: "A post" }).meta);
    expect(meta).not.toHaveProperty("description");
    expect(meta).not.toHaveProperty("og:description");
  });

  test("shares a page's own image as an absolute URL, in a large card", () => {
    const meta = metaByKey(pageHead({ image: "/assets/thumb.jpg" }).meta);
    expect(meta["og:image"]).toBe(new URL("/assets/thumb.jpg", site).href);
    expect(meta["twitter:card"]).toBe("summary_large_image");
  });

  test("falls back to the default image, with no card type", () => {
    const meta = metaByKey(pageHead().meta);
    expect(meta["og:image"]).toBe(new URL(defaultImage, site).href);
    expect(meta).not.toHaveProperty("twitter:card");
  });
});
