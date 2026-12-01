<script lang="ts">
  import { onMount } from "svelte";
  import { fmtNumber, i18n } from "$lib/i18n/index.svelte.ts";
  import { nav } from "$lib/stores/nav.svelte.ts";
  import { reader } from "$lib/stores/reader.svelte.ts";
  import Icon from "./Icon.svelte";

  const position = $derived(reader.position);
  const surah = $derived(
    position ? reader.surahs.find((entry) => entry.number === position.surah) ?? null : null,
  );

  onMount(() => {
    if (!reader.surahs.length) void reader.loadIndex();
  });

  function open() {
    if (position) nav.go("reader", position.surah, position.ayah);
  }
</script>

{#if position && surah}
  <button
    type="button"
    onclick={open}
    class="card mt-4 flex w-full items-center gap-3 rounded-2xl p-4 text-start transition-colors hover:border-primary/35 hover:bg-primary-soft/25"
  >
    <span class="grid size-10 shrink-0 place-items-center rounded-xl bg-primary-soft text-primary">
      <Icon name="bookOpen" size={17} />
    </span>
    <span class="min-w-0 flex-1">
      <span class="block text-[10px] font-bold uppercase tracking-[0.16em] text-accent-ink">
        {i18n.t("quran.continue")}
      </span>
      <span class="mt-0.5 block truncate text-sm font-medium text-text">
        {i18n.t("reader.surahLabel", { name: surah.name })}
        <span class="text-muted">·</span>
        {i18n.t("reader.ayah")} {fmtNumber(position.ayah)}
      </span>
    </span>
    <Icon name="chevron" size={15} class="shrink-0 text-muted rtl:rotate-180" />
  </button>
{/if}
