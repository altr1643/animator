//// The library of saved drawings. A drawing is a name and the source of its draw
//// function.

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String


pub type Library {
  Library(drawings: List(#(String, String)), selected: String)
}

const names_key = "animator.library.names"
const selected_key = "animator.library.selected"

fn source_key(name: String) -> String {
  "animator.library.source:" <> name
}

pub fn load() -> Library {
  let drawings = case storage_get(names_key) {
    Ok(raw) ->
      case json.parse(raw, decode.list(decode.string)) {
        Ok(names) -> list.filter_map(names, fn(name) {
          case storage_get(source_key(name)) {
            Ok(source) -> Ok(#(name, source))
            Error(_) -> Error(Nil)
          }
        })
        Error(_) -> examples.all
      }
    Error(_) -> examples.all
  }
  let drawings = case drawings {
    [] -> examples.all
    _ -> drawings
  }
  let assert [#(first, _), ..] = drawings
  let selected = case storage_get(selected_key) {
    Ok(name) -> case list.any(drawings, fn(pair) { pair.0 == name }) {
      True -> name
      False -> first
    }
    Error(_) -> first
  }
  Library(drawings, selected)
}

pub fn source(library: Library) -> String {
  case list.find(library.drawings, fn(pair) { pair.0 == library.selected }) {
    Ok(pair) -> pair.1
    Error(_) -> ""
  }
}

pub fn save(library: Library) -> Nil {
  list.each(library.drawings, fn(pair) {
    storage_set(source_key(pair.0), pair.1)
  })
  storage_set(names_key, json.to_string(json.array(
    list.map(library.drawings, fn(pair) { pair.0 }), json.string,
  )))
  storage_set(selected_key, library.selected)
}

pub fn edit(library: Library, text: String) -> Library {
  Library(..library, drawings: list.map(library.drawings, fn(pair) {
    case pair.0 == library.selected {
      True -> #(pair.0, text)
      False -> pair
    }
  }))
}

pub fn select(library: Library, name: String) -> Library {
  case list.any(library.drawings, fn(pair) { pair.0 == name }) {
    True -> Library(..library, selected: name)
    False -> library
  }
}

pub fn create(library: Library, name: String, text: String) -> Library {
  case list.any(library.drawings, fn(pair) { pair.0 == name }) {
    True -> select(library, name)
    False -> Library(list.append(library.drawings, [#(name, text)]), name)
  }
}
