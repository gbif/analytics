# "enums" (constant factors after interp is done). Unknown is expected to be first
borFactors <- c("Unknown", "Observation", "Specimen", "Other")
kingdomFactors <- c("Unknown", "Animalia", "Plantae", "Other")
rankFactors <- c("Unknown", "Higher taxon", "Genus", "Species", "Infraspecies")
geospatialFactors <- c("Unknown", "Georeferenced", "CountryOnly")
temporalFactors <- c("Unknown", "YearMonthDay", "YearMonth", "Year")

# January snapshots used in the temporal facets (e.g. collection year).
oldYearEnds <- c("2007-12-19", "2008-12-17", "2009-12-16", "2010-11-17", "2012-01-18", "2012-12-11", "2013-12-20", "2015-01-19", "2016-01-04", "2016-12-27")
yearEnds <- c("2017-12-22", "2019-01-01", "2020-01-01", "2021-01-01", "2022-01-01", "2023-01-01", "2024-01-01", "2025-01-01", "2026-01-01", "2027-01-01")
#              ^^^^^^^^^^                                ^^^^^^^^^^                                ^^^^^^^^^^                                ^^^^^^^^^^ ← Last one must be EITHER the January snapshot at the start of the year, OR the current snapshot (replacing the January one until next year).
# Split into four, spread across 10 years.
temporalFacetSnapshots <- tail(yearEnds, 10)[c(1, 4, 7, 10)]

# minimum year to plot on year range charts
minPlotYear <- 1950

# used to reduce record counts to counts per million, thousand etc
mill_formatter <- function(x) {
  lab <- x / 1000000
}
kilo_formatter <- function(x) {
  lab <- x / 1000
}

savePng <- function(plot, file) {
  print(paste("Writing web plot: ", file))
  ggsave(filename=file, plot=plot, width=8, height=6);
}

saveSvg <- function(plot, file) {
  print(paste("Writing svg plot: ", file))
  ggsave(filename=file, plot=plot, device='svg', width=8, height=6)
}

# rewrite kingdom
interpKingdom <- function(id) {
  if (id=="S") {
    return("Unknown")
  } else if (id=="N") {
    return("Animalia")
  } else if (id=="P") {
    return("Plantae")
  }
  return("Other")
}

# rewrite kingdom
interpRank <- function(rank) {
  if ("Infraspecies"== rank) {
    return("Infraspecies")
  } else if ("Species"== rank) {
    return("Species")
  } else if ("Genus"== rank) {
    return("Genus")
  }
  return("Higher taxon")
}

interpBasisOfRecord <- function(bor) {
  if (bor %in% c("MACHINE_OBSERVATION", "OBSERVATION", "HUMAN_OBSERVATION")) {
    return("Observation")
  } else if (bor %in% c("PRESERVED_SPECIMEN")) {
    return("Specimen")
  } else if (bor %in% c("UNKNOWN")) {
    return("Unknown")
  } else {
    return("Other")
  }
}

# inserts a 0 count for every combination of missing factors at every timestamp
populate_factors <- function(fileData, columnsToCheck) {
  finalData <- fileData
  doBor <- 'basisOfRecord' %in% columnsToCheck
  doRank <- 'rank' %in% columnsToCheck
  doGeo <- 'georeferenced' %in% columnsToCheck
  doTemporal <- 'temporal' %in% columnsToCheck
  doKingdom <- 'kingdom' %in% columnsToCheck

  for (targetSnapshot in unique(fileData$snapshot)) {
    snapshotData <- fileData[ which(fileData$snapshot==targetSnapshot), ]

    # check if a "count" column needs adding in
    if ("occurrenceCount" %in% colnames(fileData)) {
      facetsData <- data.frame(snapshot=as.Date(targetSnapshot, origin = "1970-01-01"), occurrenceCount=0)
    } else if ("speciesCount" %in% colnames(fileData)) {
      facetsData <- data.frame(snapshot=as.Date(targetSnapshot, origin = "1970-01-01"), speciesCount=0)
    } else {
      # don't think this path is ever used
      facetsData <- data.frame(snapshot=as.Date(targetSnapshot, origin = "1970-01-01"))
    }

    if (doBor) {
      missingBorFactors <- setdiff(borFactors, unique(snapshotData$basisOfRecord))
      bor <- if (length(missingBorFactors) > 0) missingBorFactors else borFactors[1]
      facetsData <- combine_factors(facetsData, bor, "basisOfRecord")
    }
    if (doRank) {
      missingRankFactors <- setdiff(rankFactors, unique(snapshotData$rank))
      rank <- if (length(missingRankFactors) > 0) missingRankFactors else rankFactors[1]
      facetsData <- combine_factors(facetsData, rank, "rank")
    }
    if (doGeo) {
      missingGeoFactors <- setdiff(geospatialFactors, unique(snapshotData$geospatial))
      geo <- if (length(missingGeoFactors) > 0) missingGeoFactors else geospatialFactors[1]
      facetsData <- combine_factors(facetsData, rank, "geospatial")
    }
    if (doTemporal) {
      missingTemporalFactors <- setdiff(temporalFactors, unique(snapshotData$temporal))
      temporal <- if (length(missingTemporalFactors) > 0) missingTemporalFactors else temporalFactors[1]
      facetsData <- combine_factors(facetsData, temporal, "temporal")
    }
    if (doKingdom) {
      missingKingdomFactors <- setdiff(kingdomFactors, unique(snapshotData$kingdom))
      kingdom <- if (length(missingKingdomFactors) > 0) missingKingdomFactors else kingdomFactors[1]
      facetsData <- combine_factors(facetsData, kingdom, "kingdom")
    }

    finalData <- rbind(facetsData, finalData)
  }

  return(finalData)
}

combine_factors <- function(facetsData, missingFactors, colName) {
  newFacets <- facetsData
  if (length(missingFactors) > 1) {
    # in order for the bind to duplicate our new column enough times to cover all combinations we have to start with
    # enough rows (multiplying existing rows by number of added factors)
    newFacets <- facetsData[rep(1:nrow(facetsData),each=length(missingFactors)),]
  }
  newFacets <- cbind(newFacets, missingFactors)
  names(newFacets)[ncol(newFacets)] <- colName
  return(newFacets)
}
