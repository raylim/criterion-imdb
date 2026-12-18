const test = require("node:test");
const assert = require("node:assert/strict");

const {
  mergeCriterionFilms,
  parseCurrentCriterionFilmApiItems,
  parseCurrentCriterionFilmCards,
} = require("../criterion-imdb-suggester");

test("suggester parses current Criterion film cards when the legacy table is gone", () => {
  const html = `
    <ul>
      <li class="P8X20G_item">
        <a href="/films/abc123/flow"></a>
        <img alt="Flow" />
        <h3 class="Xfr99W_title">Flow</h3>
        <span>2024</span><span>1 hr 25 min</span>
      </li>
      <li class="P8X20G_item">
        <a href="/collections/not-a-film"></a>
        <h3>Animation</h3>
      </li>
      <li class="P8X20G_item">
        <a href="/films/abc123/flow"></a>
        <h3>Flow</h3>
        <span>2024</span>
      </li>
    </ul>
  `;

  assert.deepEqual(parseCurrentCriterionFilmCards(html), [{
    title: "Flow",
    director: "",
    country: "",
    year: 2024,
    url: "https://www.criterionchannel.com/films/abc123/flow",
  }]);
});

test("suggester maps the current Criterion catalog API to films and excludes series", () => {
  assert.deepEqual(parseCurrentCriterionFilmApiItems([
    {
      contentType: "film",
      mediaid: "abc123",
      release_date: "2024-01-01",
      title: "A Film & A Story",
    },
    {
      contentType: "series",
      mediaid: "series123",
      release_date: "2024-01-01",
      title: "A Series",
    },
  ]), [{
    title: "A Film & A Story",
    director: "",
    country: "",
    year: 2024,
    url: "https://www.criterionchannel.com/films/abc123/a-film-and-a-story",
  }]);
});

test("suggester merges current catalog records with richer supplemental metadata", () => {
  assert.deepEqual(mergeCriterionFilms([
    {
      title: "Flow",
      director: "",
      country: "",
      year: 2024,
      url: "https://www.criterionchannel.com/films/abc123/flow",
    },
  ], [
    {
      title: "Flow",
      director: "Gints Zilbalodis",
      country: "Latvia",
      year: 2024,
      url: "https://www.criterionchannel.com/flow",
    },
  ]), [{
    title: "Flow",
    director: "Gints Zilbalodis",
    country: "Latvia",
    year: 2024,
    url: "https://www.criterionchannel.com/films/abc123/flow",
  }]);
});
