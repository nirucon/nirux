//! Program generations: atomic activation, garbage collection and status.
//! The rules are those of `activate`, `sync_front_links` and
//! `gc_generations` in src/50-release.sh.

use crate::report::{n, s};
use crate::store::{self, Store};
use crate::util::{self, fail, Res};
use std::collections::HashSet;
use std::fs;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

/// Make GEN (a directory in `generations/`) the active generation: adopt it
/// into the store, point the constant front links `BIN/PROG ->
/// STATE/current/bin/PROG` at every program it has, then swap `previous` and
/// `current` with one rename each, and drop front links whose program the
/// new generation lacks.
pub fn activate(state: &Path, bin: &Path, gen: &Path, adopt: bool) -> Res<()> {
    let gens = state.join("generations");
    let canon =
        fs::canonicalize(gen).map_err(|e| util::Fail::new(format!("{}: {e}", gen.display())))?;
    let gens_canon = fs::canonicalize(&gens).unwrap_or(gens.clone());
    if canon.parent() != Some(gens_canon.as_path()) || !canon.is_dir() {
        return fail(format!(
            "{} is not a generation in {}",
            gen.display(),
            gens.display()
        ));
    }
    if adopt {
        let st = Store::new(state);
        let running = store::running_exes();
        match st.adopt(gen, &running) {
            Ok(_) => {
                let _ = fs::write(gen.join(store::STAMP), "1\n");
            }
            Err(e) => {
                eprintln!("nirux: warning: the new generation was not linked into the store: {e}")
            }
        }
    }
    fs::create_dir_all(bin)?;
    let current = state.join("current");
    let old = fs::read_link(&current).ok();
    if let Ok(rd) = fs::read_dir(gen.join("bin")) {
        let mut names: Vec<String> = rd
            .flatten()
            .filter(|e| fs::metadata(e.path()).map(|m| m.is_file()).unwrap_or(false))
            .map(|e| e.file_name().to_string_lossy().into_owned())
            .collect();
        names.sort();
        for prog in names {
            util::switch_link(&bin.join(&prog), &current.join("bin").join(&prog))?;
        }
    }
    if let Some(old) = &old {
        util::switch_link(&state.join("previous"), old)?;
    }
    util::switch_link(&current, gen)?;
    util::sync_dir(state);
    sync_front_links(state, bin);
    util::sync_dir(bin);
    Ok(())
}

pub fn sync_front_links(state: &Path, bin: &Path) {
    let prefix = format!("{}/current/bin/", state.display());
    let Ok(rd) = fs::read_dir(bin) else { return };
    for e in rd.flatten() {
        let p = e.path();
        let Ok(t) = fs::read_link(&p) else { continue };
        let t = t.to_string_lossy();
        if let Some(prog) = t.strip_prefix(&prefix) {
            if !state.join("current/bin").join(prog).exists() {
                let _ = fs::remove_file(&p);
            }
        }
    }
}

/// `gc_generations`: keep current, previous, every generation a running
/// program executes from, and the KEEP newest; remove the rest, then the
/// store blobs nothing links to any more.
pub fn gc(state: &Path, keep: usize, dry: bool) -> Res<()> {
    let gens = state.join("generations");
    let Ok(dir) = fs::canonicalize(&gens) else {
        return Ok(());
    };
    let current = fs::canonicalize(state.join("current")).ok();
    let previous = fs::canonicalize(state.join("previous")).ok();
    let running: HashSet<PathBuf> = store::running_exes()
        .into_iter()
        .filter_map(|p| {
            p.strip_prefix(&dir)
                .ok()
                .and_then(|r| r.components().next())
                .map(|c| dir.join(c))
        })
        .collect();
    let mut list: Vec<(i64, i64, String, PathBuf)> = Vec::new();
    for e in fs::read_dir(&dir)?.flatten() {
        let name = e.file_name().to_string_lossy().into_owned();
        if name.starts_with('.') {
            continue;
        }
        let p = e.path();
        let Ok(m) = fs::symlink_metadata(&p) else {
            continue;
        };
        if !m.is_dir() {
            continue;
        }
        list.push((m.mtime(), m.mtime_nsec(), name, p));
    }
    // Newest first, like `ls -t`.
    list.sort_by(|a, b| b.0.cmp(&a.0).then(b.1.cmp(&a.1)).then(a.2.cmp(&b.2)));
    let (mut seen, mut removed, mut kept) = (0usize, 0usize, 0usize);
    for (_, _, name, p) in &list {
        seen += 1;
        let reason = if Some(p) == current.as_ref() {
            Some("current")
        } else if Some(p) == previous.as_ref() {
            Some("previous")
        } else if running.contains(p) {
            Some("running")
        } else if seen <= keep {
            Some("recent")
        } else {
            None
        };
        if let Some(r) = reason {
            kept += 1;
            if dry {
                println!("keep   {name} ({r})");
            }
            continue;
        }
        if dry {
            println!("remove {name}");
        } else {
            let _ = fs::remove_dir_all(p);
        }
        removed += 1;
    }
    if !dry {
        // The files apps had before they moved into generations are needed
        // only while a generation from before is left to roll back to.
        let legacy = state.join("legacy-apps");
        if legacy.is_dir() {
            let pre = fs::read_dir(&dir)
                .map(|rd| {
                    rd.flatten()
                        .any(|e| e.path().is_dir() && !e.path().join("apps").is_dir())
                })
                .unwrap_or(false);
            if !pre {
                let _ = fs::remove_dir_all(&legacy);
            }
        }
    }
    if dry {
        println!("Would remove {removed} of {seen} generations; {kept} kept.");
    } else if removed > 0 {
        println!(
            "Removed {removed} old program generations; {kept} kept (current, previous, running and the {keep} newest)."
        );
    }
    let (blobs, bytes) = Store::new(state).gc(dry);
    if blobs > 0 {
        if dry {
            println!(
                "Would free {} in the content store ({blobs} files).",
                util::human(bytes)
            );
        } else {
            println!(
                "Freed {} in the content store ({blobs} files).",
                util::human(bytes)
            );
        }
    }
    Ok(())
}

pub fn status(state: &Path, json: bool) -> Res<()> {
    let current = fs::canonicalize(state.join("current")).ok();
    let previous = fs::canonicalize(state.join("previous")).ok();
    let mut gens: Vec<(i64, String, PathBuf)> = Vec::new();
    if let Ok(rd) = fs::read_dir(state.join("generations")) {
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            let p = fs::canonicalize(e.path()).unwrap_or(e.path());
            if name.starts_with('.') || !p.is_dir() {
                continue;
            }
            gens.push((fs::metadata(&p).map(|m| m.mtime()).unwrap_or(0), name, p));
        }
    }
    gens.sort_by_key(|g| std::cmp::Reverse(g.0));
    let st = Store::new(state);
    let (mut blobs, mut blob_bytes) = (0u64, 0u64);
    if let Ok(rd) = fs::read_dir(&st.root) {
        for e in rd.flatten() {
            if util::is_sha256(&e.file_name().to_string_lossy()) {
                if let Ok(m) = e.metadata() {
                    blobs += 1;
                    blob_bytes += m.blocks() * 512;
                }
            }
        }
    }
    let trees: Vec<PathBuf> = vec![state.join("generations"), st.root.clone()];
    // Apparent: what the generations would take as plain copies; used: the
    // blocks the generations and the store take together.
    let (apparent, _, _) = store::usage(&trees[..1]);
    let (_, unique, _) = store::usage(&trees);
    let name_of = |p: &Option<PathBuf>| {
        p.as_ref()
            .and_then(|p| p.file_name())
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_default()
    };
    if json {
        let mut g = String::from("[");
        for (i, (_, name, p)) in gens.iter().enumerate() {
            if i > 0 {
                g.push(',');
            }
            g.push_str(&format!(
                "{{\"name\":{},\"version\":{},\"current\":{},\"previous\":{},\"in_store\":{}}}",
                s(name),
                s(&util::generation_version(p)),
                Some(p) == current.as_ref(),
                Some(p) == previous.as_ref(),
                p.join(store::STAMP).exists()
            ));
        }
        g.push(']');
        println!(
            "{{\"current\":{},\"current_version\":{},\"previous\":{},\"generations\":{g},\"store\":{{\"blobs\":{},\"bytes\":{}}},\"disk\":{{\"apparent\":{},\"used\":{}}},\"session\":{}}}",
            s(&name_of(&current)),
            s(&current.as_ref().map(|p| util::generation_version(p)).unwrap_or_default()),
            s(&name_of(&previous)),
            n(blobs),
            n(blob_bytes),
            n(apparent),
            n(unique),
            crate::session::status_json(state)
        );
    } else {
        println!("current:   {}", name_of(&current));
        println!("previous:  {}", name_of(&previous));
        println!("generations: {}", gens.len());
        println!("store:     {blobs} files, {}", util::human(blob_bytes));
        println!(
            "disk:      {} on disk for {} of generation files",
            util::human(unique),
            util::human(apparent)
        );
    }
    Ok(())
}
