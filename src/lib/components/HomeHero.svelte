<script lang="ts">
  import { i18n } from "$lib/i18n/index.svelte.ts";
  import { nav } from "$lib/stores/nav.svelte.ts";
  import Icon from "./Icon.svelte";
</script>

<section class="card relative mt-4 overflow-hidden rounded-2xl px-7 py-8">
  <div class="pointer-events-none absolute -end-24 -top-28 size-64 rounded-full bg-accent/[0.07] blur-3xl"></div>
  <div class="pointer-events-none absolute -bottom-28 start-10 size-52 rounded-full bg-primary/[0.06] blur-3xl"></div>
  <div class="relative max-w-xl">
    <p class="text-[10px] font-bold uppercase tracking-[0.24em] text-accent-ink">
      {i18n.t("app.tagline")}
    </p>
    <h1 class="mt-2 pb-1 font-quran text-[2.1rem] leading-[1.35] text-text">{i18n.t("app.name")}</h1>
    <p class="mt-3 text-sm leading-relaxed text-muted">{i18n.t("home.heroLine")}</p>
    <div class="mt-6 flex flex-wrap gap-2.5">
      <button type="button" onclick={() => nav.go("quran")} class="btn btn-primary">
        <Icon name="book" size={16} />
        {i18n.t("home.startQuran")}
      </button>
      <button type="button" onclick={() => nav.go("radio")} class="btn btn-outline">
        <Icon name="radio" size={16} />
        {i18n.t("home.startRadio")}
      </button>
      <button type="button" onclick={() => nav.go("explore")} class="btn btn-outline">
        <Icon name="sparkle" size={16} />
        {i18n.t("home.startExplore")}
      </button>
    </div>
  </div>
</section>
