import getUrl from "#lib/server/urlService.js";
import { error } from "@sveltejs/kit";
import { Effect } from "effect";
import type { PageServerLoad } from "./$types";

export const load: PageServerLoad = async ({ params, setHeaders }) => {
  const url = await Effect.runPromise(getUrl(params.hashedUrl));

  if (!url) {
    // Short TTL so a hash created right after a miss isn't stuck on a cached 404.
    setHeaders({ "cache-control": "s-maxage=300" });
    throw error(404);
  }

  // A short link's target never changes, so hits can be cached for a day.
  setHeaders({ "cache-control": "s-maxage=86400" });

  return { url };
};
