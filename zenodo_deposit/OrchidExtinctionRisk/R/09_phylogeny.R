# =============================================================================
# 09_phylogeny.R
# =============================================================================
# PURPOSE (2026 revision -- addresses Handling Editor + Reviewer 2):
#   Build a phylogeny for the Caribbean orchid species and quantify whether
#   conservation risk (threatened vs not) shows phylogenetic signal. This is the
#   empirical basis for the phylogenetically-corrected re-analysis in
#   10_phylo_model_selection.R and the GLMM robustness check in 11_glmm_robustness.R.
#
# WHY:
#   The editor and Reviewer 2 note that threat status usually shows phylogenetic
#   signal, so trait-risk associations could be inflated by pseudoreplication
#   (e.g. threatened species clustered in a few genera). We (i) test for that
#   signal and (ii) build the tree(s) used to correct for it downstream.
#
# APPROACH:
#   PRIMARY tree   : Open Tree of Life induced subtree (rotl), Grafen branch lengths.
#   FALLBACK/robust: taxonomy tree (family/genus/species) with Grafen lengths,
#                    used if OTL is unavailable and as a sensitivity check.
#   SIGNAL         : Fritz & Purvis D statistic for a binary trait (caper::phylo.d).
#
# INPUTS : data/processed/orchid_clean.csv  (now carries `species`, `genero`)
# OUTPUTS: cache/phylo_tree_otl.rds     -- OTL tree (ultrametric-ish, Grafen)
#          cache/phylo_tree_taxo.rds    -- taxonomy fallback tree
#          cache/phylo_tipmatch.csv     -- species -> tree tip mapping + match flags
#          output/tables/phylo_signal_D.csv -- D statistic results
# =============================================================================

source("R/00_config.R")

suppressPackageStartupMessages({
  library(ape)
  # rotl, caper, phytools loaded lazily below with clear messages if missing.
})

need <- function(pkg) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("Package '", pkg, "' is required for 09_phylogeny.R. ",
         "Install with install.packages('", pkg, "').")
  }
}

section("09_phylogeny.R  -- phylogeny + phylogenetic signal in threat status")

# -----------------------------------------------------------------------------
# STEP 1: Load the full analysis set (240 species) with taxonomy
# -----------------------------------------------------------------------------
# Requires the patched 01_data_prep.R to have been re-run so that orchid_clean.csv
# carries `species` and `genero`. (Re-running 01 does NOT change the train/test
# split or imputations -- it only adds ID columns.)
clean <- readr::read_csv("data/processed/orchid_clean.csv", show_col_types = FALSE)
stopifnot(all(c("species", "genero", "riesgo") %in% names(clean)))

# One row per species. If a species appears more than once, keep the first
# (identical taxonomy); flag duplicates for the user.
dups <- clean$species[duplicated(clean$species)]
if (length(dups) > 0) {
  message(">> NOTE: ", length(unique(dups)),
          " species appear more than once in orchid_clean.csv: ",
          paste(unique(dups), collapse = ", "))
}
sp_tab <- clean |>
  dplyr::mutate(riesgo = factor(riesgo, levels = c(NEG_CLASS, POS_CLASS))) |>
  dplyr::distinct(species, .keep_all = TRUE) |>
  dplyr::select(species, genero, riesgo)

message(">> Unique species: ", nrow(sp_tab),
        " | Threatened: ", sum(sp_tab$riesgo == POS_CLASS),
        " | Not: ", sum(sp_tab$riesgo == NEG_CLASS))

# -----------------------------------------------------------------------------
# STEP 2: PRIMARY -- Open Tree of Life induced subtree via rotl
# -----------------------------------------------------------------------------
# Data source note (author decision, for Methods): the study is restricted to the
# Caribbean, all measured from a single source (Ackerman), to hold data-collection
# method constant and avoid the between-region heterogeneity seen when Australian
# taxa were included in preliminary work.
build_otl_tree <- function(species) {
  need("rotl")
  message(">> Matching ", length(species), " names to Open Tree taxonomy (TNRS)...")
  mt <- rotl::tnrs_match_names(species, context_name = "Land plants")

  # Map each TNRS row back to the ORIGINAL species string (search_string is
  # lower-cased). This lets us relabel tree tips with OUR names so no species is
  # lost to canonical-name / synonym string mismatches downstream.
  mt$orig <- species[match(mt$search_string, tolower(species))]

  matched <- mt[!is.na(mt$ott_id), , drop = FALSE]
  # If two of our names resolve to the same OTT id (synonyms), keep the first.
  dup <- duplicated(matched$ott_id)
  if (any(dup))
    message(">> ", sum(dup), " species share an OTT id with another; dropping: ",
            paste(matched$orig[dup], collapse = ", "))
  matched <- matched[!dup, , drop = FALSE]
  message(">> TNRS matched ", nrow(matched), " / ", length(species), " names",
          " (", sum(mt$approximate_match, na.rm = TRUE), " approximate).")

  # Induced subtree, tips labelled by OTT id (unambiguous), then relabel to orig.
  ott <- matched$ott_id
  tr <- tryCatch(
    rotl::tol_induced_subtree(ott_ids = ott, label_format = "id"),
    error = function(e) {
      bad <- regmatches(conditionMessage(e),
                        gregexpr("ott[0-9]+", conditionMessage(e)))[[1]]
      bad_id <- as.numeric(sub("ott", "", bad))
      keep <- !ott %in% bad_id
      message(">> Dropping ", sum(!keep), " taxa not in synthetic tree; retrying.")
      rotl::tol_induced_subtree(ott_ids = ott[keep], label_format = "id")
    }
  )
  # Relabel tips: "ott12345" -> original species string
  tip_ott <- as.numeric(sub("ott", "", tr$tip.label))
  tr$tip.label <- matched$orig[match(tip_ott, matched$ott_id)]
  if (any(is.na(tr$tip.label)))                       # drop any unmapped tips
    tr <- ape::drop.tip(tr, which(is.na(tr$tip.label)))

  list(tree = tr, match = mt)
}

otl <- tryCatch(build_otl_tree(sp_tab$species),
                error = function(e) {
                  message("!! OTL tree construction failed: ", conditionMessage(e))
                  message("   Proceeding with taxonomy fallback only.")
                  NULL
                })

tree_otl <- NULL
if (!is.null(otl)) {
  tr <- otl$tree
  tr <- ape::multi2di(tr)                       # resolve polytomies (0-length)
  tr <- ape::compute.brlen(tr, method = "Grafen")  # add branch lengths
  if (!ape::is.rooted(tr)) tr <- phytools::midpoint.root(tr)
  tree_otl <- tr
  cache_write(tree_otl, "phylo_tree_otl.rds")

  # Save the name-match table for transparency / supplement
  readr::write_csv(
    dplyr::as_tibble(otl$match) |>
      dplyr::select(orig, search_string, unique_name, ott_id,
                    approximate_match, is_synonym),
    cache_path("phylo_tipmatch.csv")
  )
  message(">> OTL tree: ", ape::Ntip(tree_otl), " tips saved to cache/phylo_tree_otl.rds")
}

# -----------------------------------------------------------------------------
# STEP 3: FALLBACK / robustness -- taxonomy tree (genus -> species)
# -----------------------------------------------------------------------------
# A simple Linnaean tree: species nested within genus, equal depth, Grafen lengths.
# Coarser than OTL, but needs no network and serves as a sensitivity check.
# as.phylo.formula() requires every variable in the formula to be a factor.
tax <- sp_tab |>
  dplyr::mutate(species_ = gsub(" ", "_", species)) |>
  dplyr::mutate(genero = factor(genero), species_ = factor(species_))
frm <- ~genero/species_
tree_taxo <- ape::as.phylo(frm, data = as.data.frame(tax), collapse = FALSE)
tree_taxo$edge.length <- rep(1, nrow(tree_taxo$edge))
tree_taxo <- ape::compute.brlen(tree_taxo, method = "Grafen")
tree_taxo$tip.label <- gsub("_", " ", tree_taxo$tip.label)
cache_write(tree_taxo, "phylo_tree_taxo.rds")
message(">> Taxonomy tree: ", ape::Ntip(tree_taxo), " tips saved to cache/phylo_tree_taxo.rds")

# -----------------------------------------------------------------------------
# STEP 4: Phylogenetic signal in threat status (Fritz & Purvis D)
# -----------------------------------------------------------------------------
# D = 1  -> phylogenetically random ; D = 0 -> Brownian-threshold clumping.
# Reports P(D from random = 1) and P(D from Brownian = 0).
signal_D <- function(tree, dat, label = "tree") {
  need("caper")
  tree$node.label <- NULL   # caper: internal node labels must not clash with tips
  if (any(duplicated(tree$tip.label)))          # drop any accidental duplicate tips
    tree <- ape::drop.tip(tree, tree$tip.label[duplicated(tree$tip.label)])
  dd <- dat |>
    dplyr::mutate(risk01 = as.integer(riesgo == POS_CLASS)) |>
    dplyr::filter(species %in% tree$tip.label) |>
    dplyr::distinct(species, .keep_all = TRUE) |>
    as.data.frame()
  tr <- ape::drop.tip(tree, setdiff(tree$tip.label, dd$species))
  # phylo.d needs a rooted, fully bifurcating tree with no basal polytomy.
  tr <- ape::multi2di(tr)                 # resolve polytomies (incl. basal)
  tr <- ape::collapse.singles(tr)
  if (!ape::is.rooted(tr)) {
    need("phytools"); tr <- phytools::midpoint.root(tr)
  }
  tr <- ape::compute.brlen(tr, method = "Grafen")  # clean branch lengths
  cd <- caper::comparative.data(phy = tr, data = dd, names.col = "species",
                                vcv = FALSE, na.omit = FALSE)
  set.seed(SEED)
  res <- caper::phylo.d(cd, binvar = risk01, permut = 1000)
  tibble::tibble(
    tree          = label,
    n_tips        = ape::Ntip(tr),
    D             = unname(res$DEstimate),
    P_random1     = unname(res$Pval1),   # P(D = 1, i.e. random)
    P_brownian0   = unname(res$Pval0)    # P(D = 0, i.e. Brownian)
  )
}

sig <- dplyr::bind_rows(
  if (!is.null(tree_otl)) signal_D(tree_otl, sp_tab, "OTL")   else NULL,
  signal_D(tree_taxo, sp_tab, "taxonomy")
)
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
readr::write_csv(sig, "output/tables/phylo_signal_D.csv")

message("\n>> Phylogenetic signal in threat status (Fritz & Purvis D):")
print(sig)
message("   D near 0 = strong clumping (Brownian); D near 1 = random.")
message("   Significant P_random1 (< 0.05) => threat IS phylogenetically clustered")
message("   => phylogenetic correction in 10/11 is warranted.")

message("\n>> 09_phylogeny.R complete.")
