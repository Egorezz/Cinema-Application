import type { SupabaseClient } from "npm:@supabase/supabase-js@2.121.0";
import { StoreError } from "../_shared/http.ts";

export type TitleRow = {
  tmdb_id: number;
  type: "movie" | "series";
  title: string;
  original_title: string | null;
  overview: string | null;
  poster_path: string | null;
  backdrop_path: string | null;
  year: number | null;
  rating: number | null;
  status: string | null;
};

export type SeasonRow = {
  season_number: number;
  name: string | null;
  poster_path: string | null;
};

export type EpisodeRow = {
  episode_number: number;
  name: string | null;
  overview: string | null;
  air_date: string | null;
  still_path: string | null;
  runtime: number | null;
  tmdb_episode_id: number;
};

export interface CatalogStore {
  knownGenreIds(): Promise<Set<number>>;
  upsertTitle(row: TitleRow): Promise<number>;
  setTitleGenres(titleId: number, genreIds: number[]): Promise<void>;
  upsertSeasons(
    titleId: number,
    rows: SeasonRow[],
  ): Promise<Map<number, number>>;
  upsertEpisodes(seasonId: number, rows: EpisodeRow[]): Promise<number>;
}

export class SupabaseCatalogStore implements CatalogStore {
  constructor(private readonly client: SupabaseClient) {}

  async knownGenreIds(): Promise<Set<number>> {
    const { data, error } = await this.client.from("genres").select("id");
    if (error) throw new StoreError("knownGenreIds", error.code);
    return new Set((data ?? []).map((row: { id: number }) => row.id));
  }

  async upsertTitle(row: TitleRow): Promise<number> {
    const { data, error } = await this.client
      .from("titles")
      .upsert(row, { onConflict: "type,tmdb_id" })
      .select("id")
      .single();
    if (error) throw new StoreError("upsertTitle", error.code);
    return (data as { id: number }).id;
  }

  async setTitleGenres(titleId: number, genreIds: number[]): Promise<void> {
    const { error } = await this.client.rpc("set_title_genres", {
      p_title_id: titleId,
      p_genre_ids: genreIds,
    });
    if (error) throw new StoreError("setTitleGenres", error.code);
  }

  async upsertSeasons(
    titleId: number,
    rows: SeasonRow[],
  ): Promise<Map<number, number>> {
    if (rows.length === 0) return new Map();
    const { data, error } = await this.client
      .from("seasons")
      .upsert(rows.map((r) => ({ title_id: titleId, ...r })), {
        onConflict: "title_id,season_number",
      })
      .select("id, season_number");
    if (error) throw new StoreError("upsertSeasons", error.code);
    return new Map(
      (data as { id: number; season_number: number }[]).map((
        s,
      ) => [s.season_number, s.id]),
    );
  }

  async upsertEpisodes(seasonId: number, rows: EpisodeRow[]): Promise<number> {
    if (rows.length === 0) return 0;
    const { error } = await this.client
      .from("episodes")
      .upsert(rows.map((r) => ({ season_id: seasonId, ...r })), {
        onConflict: "season_id,episode_number",
      });
    if (error) throw new StoreError("upsertEpisodes", error.code);
    return rows.length;
  }
}
