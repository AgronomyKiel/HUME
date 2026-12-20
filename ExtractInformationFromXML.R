library(tools)
library(xml2)
library(dplyr)






ReadDelphiDocumentationXML <- function(fn_xml_docu) {
  tryCatch(xml2::read_xml(fn_xml_docu), error = function(parse_error) {
    size <- file.size(fn_xml_docu)
    if (is.na(size) || size == 0) stop(parse_error)

    # The Delphi XML export can omit the value of a param's name attribute.
    # Repair that tag in memory and parse strictly again.
    source_xml <- rawToChar(readBin(fn_xml_docu, "raw", n = size))
    empty_param_name <- "(?s)<!--.*?-->(*SKIP)(*F)|<!\\[CDATA\\[.*?\\]\\]>(*SKIP)(*F)|(<param[ \\t\\r\\n]+name[ \\t\\r\\n]*=[ \\t\\r\\n]*)(?=/?>)"
    repaired_xml <- gsub(empty_param_name, '\\1""', source_xml,
                         perl = TRUE, useBytes = TRUE)
    if (identical(repaired_xml, source_xml)) stop(parse_error)

    xml2::read_xml(charToRaw(repaired_xml))
  })
}

ExtractXMLDocuInformation <- function(fn_xml_docu, ClassName = "TPenMonteith",
                                      doc = ReadDelphiDocumentationXML(fn_xml_docu)) {


  # Find the<namespace node
  # this is always the first node in the XML file
  ns_node <- xml_find_first(doc, './/devnotes')

  # Extract relevant devnotes subfields for the markdown text
  # from the namespace node
#  summary_text <- xml_text(xml_find_first(ns_node, ".//summary"))
  summary_text <- xml_text(xml_find_first(ns_node, ".//summary"))
  author_text <- xml_text(xml_find_first(ns_node, ".//author"))
  timestamp_text <- xml_text(xml_find_first(ns_node, ".//Timestamp"))

  # Extract reference items
  references <- xml_find_all(ns_node, ".//References/item")
  reference_list <- paste0("- ", xml_text(references), collapse = "\n")

  # Combine into markdown string
  md_text <- paste0(
    "## Short Info\n",
    summary_text, "\n\n",
    "## Author(s)\n",
    author_text, "\n\n",
    "## Timestamp\n",
    timestamp_text, "\n\n",
    "## Key References\n",
    reference_list, "\n\n"
  )


  # find all class nodes
  classes_nodes <- xml_find_all(doc, ".//class")
  # Extract relevant information into a data frame
  classes_df <- data.frame(
    name = xml_attr(classes_nodes, "name"),
    type = xml_attr(classes_nodes, "type"),
    summary = sapply(classes_nodes, function(node) {
      summary_node <- xml_find_first(node, ".//summary")
      if (!is.na(summary_node)) xml_text(summary_node) else NA_character_
    }),
    value = sapply(classes_nodes, function(node) {
      value_node <- xml_find_first(node, "value")
      if (!is.na(value_node)) xml_text(value_node) else NA_character_
    }),
    stringsAsFactors = FALSE
  )



  # Find the node for the Class of function parameter ClassName

  ClassNoteText <- paste0(".//class[@name='", ClassName,"']")
  class_node <- if (is.null(ClassName)) xml_root(doc) else xml_find_first(doc, ClassNoteText)
  #  class_node <- xml_find_first(doc, ".//class[@name='ClassName']")


  # Traverse all <ancestor> elements recursively
  ancestor_nodes <- xml_find_all(class_node, ".//ancestor")

  # Extract the name attribute of each ancestor
  ancestor_names <- xml_attr(ancestor_nodes, "name")


  # Extract <propertyref> elements of the class
  property_refs <- xml_find_all(class_node, ".//propertyref")

  property_df <- data.frame(
    name       = xml_attr(property_refs, "name"),
    visibility = xml_attr(property_refs, "visibility"),
    stringsAsFactors = FALSE
  )


  # find all nodes for enumeration nodes
  enum_nodes <- xml_find_all(doc, ".//enum")

  # Extract relevant data
  enum_df <- data.frame(
    name = xml_attr(enum_nodes, "name"),
    summary = vapply(enum_nodes, function(node) {
      summary_node <- xml_find_first(node, ".//summary")
      if (!is.na(summary_node)) xml_text(summary_node) else NA_character_
    }, character(1)),
    elements = vapply(enum_nodes, function(node) {
      elements <- xml_find_all(node, ".//element")
      element_names <- xml_attr(elements, "name")
      paste(element_names, collapse = ", ")
    }, character(1)),
    stringsAsFactors = FALSE
  )


  # Find all <const> nodes
  const_nodes <- xml_find_all(doc, ".//const")

  # Extract relevant information into a data frame
  const_df <- data.frame(
    name = xml_attr(const_nodes, "name"),
    type = xml_attr(const_nodes, "type"),
    summary = sapply(const_nodes, function(node) {
      summary_node <- xml_find_first(node, ".//summary")
      if (!is.na(summary_node)) xml_text(summary_node) else NA_character_
    }),
    value = sapply(const_nodes, function(node) {
      value_node <- xml_find_first(node, "value")
      if (!is.na(value_node)) xml_text(value_node) else NA_character_
    }),
    stringsAsFactors = FALSE
  )


  # enumeration nodes are also in the const nodes listed
  # they should not show up again
  const_df <- const_df %>% filter(!(type %in% enum_df$name))


  # Get all <function> nodes inside this class
  fun_nodes <- xml_find_all(class_node, "./function | ./members/function")

  # Build the data frame
  fun_df <- data.frame(
    name = xml_attr(fun_nodes, "name"),
    visibility = xml_attr(fun_nodes, "visibility"),
    parameters = sapply(fun_nodes, function(fn) {
      params <- xml_find_all(fn, ".//parameters/parameter")
      if (length(params) == 0) return("")
      paste(
        sapply(params, function(p) {
          paste0(xml_attr(p, "name"), ": ", xml_attr(p, "type"))
        }),
        collapse = "; "
      )
    }),
    summary = sapply(fun_nodes, function(fn) {
      summary_node <- xml_find_first(fn, ".//devnotes/summary")
      if (!is.na(summary_node)) xml_text(summary_node) else NA_character_
    }),
    ParSummary = sapply(fun_nodes, function(fn) {
      param_nodes <- xml_find_all(fn, ".//devnotes/param")
      if (length(param_nodes) == 0) return("")
      paste(
        sapply(param_nodes, function(p) {
          pname <- xml_attr(p, "name")
          ptext <- xml_text(p)
          if (is.na(pname) || !nzchar(pname)) return(trimws(ptext))
          paste0(pname, ": ", trimws(ptext))
        }),
        collapse = "; "
      )
    }),
    stringsAsFactors = FALSE
  )


  # Get all <procedure> nodes inside this class
  proc_nodes <- xml_find_all(class_node, "./procedure | ./members/procedure")

  # Build the data frame
  proc_df <- data.frame(
    name = xml_attr(proc_nodes, "name"),
    visibility = xml_attr(proc_nodes, "visibility"),
    parameters = sapply(proc_nodes, function(fn) {
      params <- xml_find_all(fn, ".//parameters/parameter")
      if (length(params) == 0) return("")
      paste(
        sapply(params, function(p) {
          paste0(xml_attr(p, "name"), ": ", xml_attr(p, "type"))
        }),
        collapse = "; "
      )
    }),
    summary = sapply(proc_nodes, function(fn) {
      summary_node <- xml_find_first(fn, ".//devnotes/summary")
      if (!is.na(summary_node)) xml_text(summary_node) else NA_character_
    }),
    ParSummary = sapply(proc_nodes, function(fn) {
      param_nodes <- xml_find_all(fn, ".//devnotes/param")
      if (length(param_nodes) == 0) return("")
      paste(
        sapply(param_nodes, function(p) {
          pname <- xml_attr(p, "name")
          ptext <- xml_text(p)
          if (is.na(pname) || !nzchar(pname)) return(trimws(ptext))
          paste0(pname, ": ", trimws(ptext))
        }),
        collapse = "; "
      )
    }),
    stringsAsFactors = FALSE
  )


  result <- list(
    md_text = md_text,
    classes_df = classes_df,
    ancestor_names = ancestor_names,
    property_df = property_df,
    enum_df = enum_df,
    const_df = const_df,
    fun_df = fun_df,
    proc_df = proc_df
  )

  return(result)

}



ExtractInformationFromCSV <- function(fn) {

  df <- read.delim(fn, header = TRUE, sep = ";")
  df.state <- df %>% filter( EntityType == "State") %>% dplyr::select(EntityName, Units, Value, Comment)
  names(df.state) <- c("State variable", "Units", "InitialValue", "Description")


  df.par <- df %>% filter( EntityType == "Parameter") %>% dplyr::select(EntityName, Units, Value, Comment)
  names(df.par) <- c("Parameter", "Units", "Value", "Description")

  df.var <- df %>% filter( EntityType == "Variable") %>% dplyr::select(EntityName, Units, Comment)
  names(df.var) <- c("Variable", "Units", "Description")

  df.ext <- df %>% filter( EntityType == "ExtVar") %>% dplyr::select(EntityName, Units, Comment, Option)
  names(df.ext) <- c("External variable", "Units", "Description", "Source")

  df.opt <- df %>% filter(EntityType == "Option" ) %>% dplyr::select(EntityName, Units, Comment)
  names(df.opt) <- c("Option", "Units", "Description")

  result <- list(
    df.state = df.state,
    df.par = df.par,
    df.var = df.var,
    df.ext = df.ext,
    df.opt = df.opt
  )

}

combine_doc_lists <- function(x, y) {
  stopifnot(setequal(names(x), names(y)))

  result <- lapply(names(x), function(nm) {
    a <- x[[nm]]
    b <- y[[nm]]

    if (is.data.frame(a) && is.data.frame(b)) {
      dplyr::bind_rows(a, b) |> dplyr::distinct()
    } else if (nm == "md_text") {
      paste(c(a, b), collapse = "\n\n")
    } else {
      unique(c(a, b))
    }
  })

  names(result) <- names(x)
  result
}

# Follow the exported class hierarchy through the component units.
LoadSourceDocumentation <- function(xml_path, class_name = NULL) {
  tables <- list(enum_df = list(), const_df = list(),
                 fun_df = list(), proc_df = list())
  unavailable <- character()
  visited <- character()
  units <- character()
  xml_dir <- dirname(xml_path)
  exports <- list.files(xml_dir, pattern = "[.]xml$", ignore.case = TRUE)
  names(exports) <- tolower(exports)

  while (TRUE) {
    unit <- file_path_sans_ext(basename(xml_path))
    source_name <- if (is.null(class_name)) unit else paste0(unit, ".", class_name)
    if (tolower(source_name) %in% visited) {
      unavailable <- c(unavailable, paste("Cyclic ancestry in", source_name))
      break
    }
    visited <- c(visited, tolower(source_name))

    if (!file.exists(xml_path)) {
      unavailable <- c(unavailable, paste("Missing export", basename(xml_path)))
      break
    }
    doc <- tryCatch(ReadDelphiDocumentationXML(xml_path), error = identity)
    if (inherits(doc, "error")) {
      unavailable <- c(unavailable, paste("Unreadable export", basename(xml_path)))
      break
    }

    class_node <- xml_root(doc)
    if (!is.null(class_name)) {
      classes <- xml_find_all(doc, ".//class")
      class_index <- match(tolower(class_name), tolower(xml_attr(classes, "name")))
      if (is.na(class_index)) {
        unavailable <- c(unavailable, paste(source_name, "is absent from the export"))
        break
      }
      class_node <- classes[[class_index]]
      class_name <- xml_attr(class_node, "name")
    }

    output <- ExtractXMLDocuInformation(xml_path, class_name, doc)
    if (!(tolower(unit) %in% units)) {
      for (key in c("enum_df", "const_df")) {
        tables[[key]][[unit]] <- output[[key]]
      }
      units <- c(units, tolower(unit))
    }
    owner <- if (is.null(class_name)) unit else class_name
    for (key in c("fun_df", "proc_df")) {
      tables[[key]][[owner]] <- output[[key]]
    }

    if (is.null(class_name)) break
    ancestor <- xml_find_first(class_node, "./ancestor")
    if (is.na(ancestor)) break
    class_name <- xml_attr(ancestor, "name")
    if (tolower(class_name) == "tsubmodel") break
    filename <- paste0(xml_attr(ancestor, "namespace"), ".xml")
    exported_name <- unname(exports[tolower(filename)])
    if (is.na(exported_name)) exported_name <- filename
    xml_path <- file.path(xml_dir, exported_name)
  }

  lapply(tables, dplyr::bind_rows, .id = "Declared in") |>
    c(list(unavailable = unavailable))
}

SourceDocumentationTable <- function(rows, empty_message) {
  if (!nrow(rows)) return(knitr::asis_output(empty_message))
  for (column in names(rows)) {
    if (is.character(rows[[column]])) {
      rows[[column]][is.na(rows[[column]])] <- ""
      rows[[column]] <- trimws(gsub("[[:space:]]+", " ", rows[[column]]))
    }
  }
  names(rows)[names(rows) == "ParSummary"] <- "Parameter documentation"
  names(rows) <- paste0(toupper(substr(names(rows), 1, 1)), substring(names(rows), 2))
  knitr::kable(rows)
}

# Delphi writes semicolon-separated fields and may leave semicolons in comments.
ReadSubmodelObjectRows <- function(path) {
  lines <- readLines(path, encoding = "UTF-8", warn = FALSE)
  # Checked-in exports include both UTF-8 and older Windows-encoded records.
  legacy_encoding <- !validUTF8(lines)
  lines[legacy_encoding] <- iconv(lines[legacy_encoding], from = "CP1252", to = "UTF-8", sub = "byte")
  lines[[1]] <- sub("^\ufeff", "", lines[[1]])
  # The selected-submodel exporter quotes the header as well as the data.
  if (startsWith(lines[[1]], '"')) {
    return(read.delim(text = lines, sep = ";", quote = '"',
                      colClasses = "character", check.names = FALSE,
                      na.strings = character(), encoding = "UTF-8"))
  }
  header <- strsplit(lines[[1]], ";", fixed = TRUE)[[1]]
  has_provenance <- "DeclarationClass" %in% header
  header <- header[nzchar(header)]

  comment <- match("Comment", header)
  fields <- strsplit(paste0(lines[-1], ";."), ";", fixed = TRUE)
  records <- lapply(fields, function(row) {
    row <- head(row, -1L)
    record <- rep(NA_character_, length(header))
    if (length(row) < comment) return(record)
    if (has_provenance && length(row) >= comment + 3L &&
        all(tail(row, 3L) == "")) {
      row <- head(row, -3L)
    }
    record[seq_len(comment - 1L)] <- row[seq_len(comment - 1L)]
    if (!has_provenance) {
      record[comment] <- sub(";+$", "", paste(row[seq.int(comment, length(row))], collapse = ";"))
      return(record)
    }

    # A declaration class is followed by at most a unit and a Pascal filename.
    candidates <- seq.int(comment + 1L, max(comment + 1L, length(row)))
    candidates <- candidates[candidates <= length(row)]
    candidates <- candidates[grepl("^T[[:alnum:]_]+$", row[candidates])]
    candidates <- candidates[vapply(candidates, function(i) {
      tail <- row[seq.int(i, length(row))][-1L]
      length(tail) <= 2L &&
        (length(tail) < 1L || grepl("^([[:alnum:]_.]+)?$", tail[[1L]])) &&
        (length(tail) < 2L || grepl("^$|[.]pas$", tail[[2L]], ignore.case = TRUE))
    }, logical(1))]

    if (length(candidates)) {
      declaration <- candidates[[1L]]
      metadata <- row[seq.int(declaration, length(row))]
      record[comment + seq_along(metadata)] <- metadata
      record[comment] <- paste(row[seq.int(comment, declaration - 1L)], collapse = ";")
    } else {
      record[comment] <- paste(row[seq.int(comment, length(row))], collapse = ";")
    }
    record
  })
  rows <- as.data.frame(do.call(rbind, records), stringsAsFactors = FALSE)
  names(rows) <- header
  rows
}

SubmodelObjectClasses <- function(xml_path, class_name) {
  doc <- ReadDelphiDocumentationXML(xml_path)
  classes <- xml2::xml_find_all(doc, ".//class")
  index <- match(tolower(class_name), tolower(xml2::xml_attr(classes, "name")))
  if (is.na(index)) stop("Class ", class_name, " is absent from ", xml_path)
  ancestors <- xml2::xml_attr(xml2::xml_find_all(classes[[index]], ".//ancestor"), "name")
  boundary <- match("tsubmodel", tolower(ancestors))
  if (is.na(boundary)) stop("TSubmodel is absent from the ancestry of ", class_name)
  c(class_name, head(ancestors, boundary - 1L))
}

LoadSubmodelObjects <- function(path, instance, xml_path, class_name,
                                representative_descendant = FALSE,
                                temperature_name = NULL) {
  rows <- ReadSubmodelObjectRows(path)
  names(rows)[tolower(names(rows)) == "submodel"] <- "Submodel"
  rows <- rows[which(rows$Submodel == instance & !is.na(rows$EntityType) &
                     nzchar(rows$EntityType)), , drop = FALSE]
  if (!nrow(rows)) stop("No objects for ", instance, " in ", path)

  scenarios <- unique(rows$IniFile[!is.na(rows$IniFile) & nzchar(rows$IniFile)])
  if (length(scenarios) > 1L) {
    rows <- rows[which(rows$IniFile == scenarios[[1L]]), , drop = FALSE]
  }
  rows$EntityType[rows$EntityType == "ExtVar"] <- "ExternalValue"
  if (!is.null(temperature_name)) {
    matches <- which(rows$EntityType == "ExternalValue" & rows$EntityName == "TMPM" &
                     grepl("weighted surface", rows$Comment, ignore.case = TRUE))
    rows$EntityName[matches] <- temperature_name
  }

  notices <- character()
  has_column <- "DeclarationClass" %in% names(rows)
  has_provenance <- has_column && any(!is.na(rows$DeclarationClass) &
                                       nzchar(trimws(rows$DeclarationClass)))
  if (has_provenance) {
    allowed <- SubmodelObjectClasses(xml_path, class_name)
    declared <- tolower(trimws(rows$DeclarationClass))
    unclassified <- is.na(declared) | !nzchar(declared)
    keep <- declared %in% tolower(allowed)
    if (!representative_descendant) keep <- keep | unclassified
    if (any(unclassified)) {
      action <- if (representative_descendant) "omitted" else "shown as unrecorded"
      notices <- c(notices, paste(sum(unclassified), "rows have no readable declaration class and are", action))
    }
    if (!any(declared %in% tolower(class_name))) {
      notices <- c(notices, paste("The export attributes no objects directly to", class_name))
    }
    rows <- rows[keep, , drop = FALSE]
    rows$DeclarationClass[is.na(rows$DeclarationClass)] <- "Unrecorded"
  } else {
    if (representative_descendant) stop("DeclarationClass is required for a descendant export")
    notices <- if (has_column) {
      "The export records no declaration classes for this instance. The tables show its configured inventory, including any framework objects"
    } else {
      "The export lacks DeclarationClass. The tables show the configured inventory with undifferentiated class ownership, including any framework objects in the export"
    }
  }

  list(rows = rows, path = path, instance = instance, scenario = head(scenarios, 1L),
       notices = notices, has_provenance = has_provenance,
       representative_descendant = representative_descendant)
}

DescribeSubmodelObjects <- function(objects) {
  text <- sprintf("The tables use %s for the configured instance %s.",
                  paste0("\x60", basename(objects$path), "\x60"),
                  paste0("\x60", objects$instance, "\x60"))
  if (length(objects$scenario)) {
    scenario <- basename(gsub("\\\\", "/", objects$scenario))
    text <- c(text, sprintf("The selected configuration is %s.", paste0("\x60", scenario, "\x60")))
  }
  if (objects$has_provenance) {
    text <- c(text, "The Declared in column identifies objects introduced by the component and its ancestors below TSubmodel.")
  }
  text <- c(text, "Values and external sources describe the selected configuration.",
            paste0(objects$notices, if (length(objects$notices)) "." else character()))
  paste(text, collapse = " ")
}

SubmodelObjectTable <- function(objects, type) {
  columns <- switch(type,
    State = c("State variable" = "EntityName", "Units" = "Units",
              "Initial value" = "Value", "Description" = "Comment"),
    Parameter = c("Parameter" = "EntityName", "Units" = "Units",
                  "Configured value" = "Value", "Description" = "Comment"),
    Variable = c("Variable" = "EntityName", "Units" = "Units", "Description" = "Comment"),
    ExternalValue = c("External variable" = "EntityName", "Units" = "Units",
                      "Description" = "Comment", "Source" = "Option"),
    Option = c("Option" = "EntityName", "Configured value" = "Option", "Description" = "Comment"),
    Constant = c("Constant" = "EntityName", "Units" = "Units", "Value" = "Value",
                 "Description" = "Comment")
  )
  if (objects$has_provenance) columns <- c(columns, "Declared in" = "DeclarationClass")
  rows <- objects$rows[objects$rows$EntityType == type, unname(columns), drop = FALSE]
  names(rows) <- names(columns)
  rows[] <- lapply(rows, function(x) {
    x[is.na(x) | x == "NA"] <- ""
    x
  })
  unique(rows)
}

ShowSubmodelObjectTable <- function(rows) {
  if (!nrow(rows)) return(knitr::asis_output("No objects of this type are recorded in the selected inventory."))
  knitr::kable(rows, format = "html", escape = TRUE)
}

