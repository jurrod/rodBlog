document.addEventListener("DOMContentLoaded", () => {

  const grid = document.querySelector(".reviews-grid");
  const controls = document.getElementById("reviews-controls");
  const search = document.getElementById("reviews-search");
  const sort = document.getElementById("reviews-sort");
  const count = document.getElementById("reviews-count");
  const empty = document.getElementById("reviews-empty");
  const reset = document.getElementById("reviews-reset");

  if (!grid || !controls || !search || !sort ||
      !count || !empty || !reset) {
    return;
  }

  const cards = Array.from(
    grid.querySelectorAll(".review-card")
  );

  const filterButtons = Array.from(
    document.querySelectorAll(
      "#reviews-filters [data-filter]"
    )
  );

  let activeFilter = "all";

  function normalize(value) {
    return String(value || "")
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .toLowerCase()
      .trim();
  }

  // Cache searchable metadata.
  const entries = cards.map(card => ({

    card,

    title: card.dataset.title || "",

    type: normalize(card.dataset.type),

    rating: card.dataset.rating?.trim()
      ? Number(card.dataset.rating)
      : null,

    date: Number(card.dataset.date) || 0,

    searchable: normalize([
      card.dataset.title,
      card.dataset.creator,
      card.dataset.type,
      card.dataset.year,
      card.dataset.genres
    ].join(" "))

  }));

  function compareRatings(a, b, ascending) {

    const aValid = a.rating !== null &&
                   Number.isFinite(a.rating);

    const bValid = b.rating !== null &&
                   Number.isFinite(b.rating);

    // Unrated reviews always appear last.
    if (!aValid && !bValid) return 0;
    if (!aValid) return 1;
    if (!bValid) return -1;

    return ascending
      ? a.rating - b.rating
      : b.rating - a.rating;
  }

  function sortEntries(a, b) {

    switch (sort.value) {

      case "oldest":
        return a.date - b.date;

      case "highest":
        return compareRatings(a, b, false);

      case "lowest":
        return compareRatings(a, b, true);

      case "az":
        return a.title.localeCompare(b.title);

      case "za":
        return b.title.localeCompare(a.title);

      case "newest":
      default:
        return b.date - a.date;
    }
  }

  function updateReviews() {

    const query = normalize(search.value);

    const terms = query
      ? query.split(/\s+/)
      : [];

    const sorted = [...entries].sort(sortEntries);

    let visibleCount = 0;

    const fragment = document.createDocumentFragment();

    sorted.forEach(entry => {

      const matchesCategory =
        activeFilter === "all" ||
        entry.type === activeFilter;

      const matchesSearch = terms.every(term =>
        entry.searchable.includes(term)
      );

      const visible =
        matchesCategory && matchesSearch;

      entry.card.hidden = !visible;

      if (visible) {
        visibleCount++;
      }

      fragment.appendChild(entry.card);

    });

    grid.appendChild(fragment);

    count.textContent =
      `${visibleCount} of ${entries.length} reviews`;

    empty.hidden =
      visibleCount !== 0 || entries.length === 0;
  }

  function setFilter(filter) {

    activeFilter = normalize(filter);

    filterButtons.forEach(button => {

      const active =
        normalize(button.dataset.filter) === activeFilter;

      button.classList.toggle("active", active);

      button.setAttribute(
        "aria-pressed",
        String(active)
      );

    });

    updateReviews();
  }

  filterButtons.forEach(button => {

    button.addEventListener("click", () => {
      setFilter(button.dataset.filter);
    });

  });

  search.addEventListener("input", updateReviews);

  sort.addEventListener("change", updateReviews);

  reset.addEventListener("click", () => {

    search.value = "";
    sort.value = "newest";

    setFilter("all");

    search.focus();

  });

  controls.hidden = false;

  updateReviews();

});