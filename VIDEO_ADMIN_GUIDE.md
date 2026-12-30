# NIDRAQUELL Video Admin & Publishing Guide (Phase 9)

This guide documents the server-side structure for uploading, licensing, reviewing, and publishing original or licensed **5–6 minute** guided relaxation and hypnosis-style videos across the **90-day NIDRAQUELL programme**.

> **Important Wellness Disclaimer:** Guided relaxation and hypnosis-style videos are **wellness content, not medical treatment**. Never market or script videos with medical claims or guaranteed cures.

---

## 1. Storage Layout (Private Bucket)

Create a **private** Supabase Storage bucket named `somniva-videos`:

```text
somniva-videos/
  day-001/
    en-master.mp4
    hi-master.mp4
    thumbnail.jpg
  day-002/
    en-master.mp4
    hi-master.mp4
    thumbnail.jpg
  ...
  day-090/
```

- Keep the bucket **private**. The Flutter app requests short-lived signed URLs via `createSignedUrl(...)` using the authenticated user session and never embeds the `service_role` key.
- Recommended encoding for mobile streaming: H.264 video (`1080p` or `720p`, `~2–4 Mbps`), AAC audio (`128 kbps`), `+faststart` moov atom at the start of the MP4 file for instant seek/resume.
- Target duration: **300–360 seconds (5–6 minutes)**. The database enforces this constraint on all non-sample published rows (`hypnosis_videos_duration_target_check`).

---

## 2. Database Content Fields (`public.hypnosis_videos`)

| Column | Purpose |
| --- | --- |
| `day_number` | Integer `1..90` mapping directly to the 90-day programme. |
| `therapy_day_id` | Optional UUID FK to `public.therapy_days` for course completion sync. |
| `session_style` | `'hypnosis_style'` or `'non_hypnosis_relaxation'` (always offer non-hypnosis options). |
| `title` / `title_hi` | English and Hindi titles. |
| `description` / `description_hi` | English and Hindi summaries. |
| `storage_bucket` / `storage_path` | Private Storage bucket and English video object path. |
| `storage_path_hi` | Optional Hindi video object path in the same bucket. |
| `video_url` / `video_url_hi` | Optional HTTPS CDN streaming URL (leave empty when using signed Storage paths). |
| `thumbnail_url` | Optional HTTPS thumbnail image URL. |
| `transcript_en` / `transcript_hi` | Full readable English and Hindi transcripts. |
| `caption_vtt_en` / `caption_vtt_hi` | WebVTT formatted captions for CC overlay during playback. |
| `license_name` / `license_url` / `attribution_text` | Verified creator/license record. |
| `is_premium` | `true` requires an active or trialing `public.subscriptions` row. |
| `content_status` | Workflow: `draft` → `in_review` → `published` → `archived`. |
| `is_published` | Controls visibility to learners (`true` only when approved & uploaded). |
| `is_sample` | `true` only for metadata-only placeholders. Must be `false` for live videos. |

---

## 3. Publishing Checklist

1. Upload original/licensed English (and Hindi) MP4 to `somniva-videos/day-XXX/`.
2. Insert or update the row in `public.hypnosis_videos` with `content_status = 'in_review'` and `is_published = false`.
3. Verify `duration_seconds` is between `300` and `360`.
4. Confirm `transcript_en`, `transcript_hi`, `caption_vtt_en`, `caption_vtt_hi`, and `license_name` are filled.
5. Check the editorial queue view:
   ```sql
   select * from public.video_publishing_queue;
   ```
6. When reviewed and approved by an admin role, set `is_sample = false`, `content_status = 'published'`, `is_published = true`, and `published_at = now()`.
