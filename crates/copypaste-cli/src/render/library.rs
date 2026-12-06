//! Tags, the Paste Queue, transforms, rules and storage.

use comfy_table::{presets, ContentArrangement, Table};
use copypaste_ipc::paste_queue::{PasteQueueState, QueueEntryStatus};
use copypaste_ipc::rules::{RuleList, RuleTrace, TraceResult};
use copypaste_ipc::storage::{StorageFootprint, UpgradeBackupInfo};
use copypaste_ipc::transforms::{Pipeline, TransformInfo};
use copypaste_ipc::HistoryTags;

use super::{one_line, relative_time};

const TEXT_WIDTH: usize = 56;

fn table(header: Vec<&str>) -> Table {
    let mut table = Table::new();
    table.load_preset(presets::UTF8_HORIZONTAL_ONLY);
    table.set_content_arrangement(ContentArrangement::Disabled);
    table.set_header(header);
    table
}

/// Bytes as B, KiB, MiB or GiB.
pub fn size_text(bytes: u64) -> String {
    const UNITS: [&str; 3] = ["KiB", "MiB", "GiB"];
    if bytes < 1024 {
        return format!("{bytes} B");
    }
    let mut value = bytes as f64 / 1024.0;
    let mut unit = 0;
    while value >= 1024.0 && unit + 1 < UNITS.len() {
        value /= 1024.0;
        unit += 1;
    }
    format!("{value:.1} {}", UNITS[unit])
}

pub fn tags_table(tags: &HistoryTags) -> String {
    if tags.tags.is_empty() {
        return "no tags yet".into();
    }
    let mut out = table(vec!["ID", "NAME"]);
    for tag in &tags.tags {
        out.add_row(vec![tag.id.clone(), tag.name.clone()]);
    }
    out.to_string()
}

pub fn queue_text(queue: &PasteQueueState) -> String {
    let collecting = if queue.collecting {
        "collecting copies"
    } else {
        "not collecting"
    };
    if queue.entries.is_empty() {
        return format!("the queue is empty; {collecting}");
    }
    let mut out = table(vec!["ENTRY", "#", "STATUS", "CONTENT"]);
    for entry in &queue.entries {
        let status = match entry.status {
            QueueEntryStatus::Pending => "next up",
            QueueEntryStatus::Pasted => "pasted",
            QueueEntryStatus::Skipped => "skipped",
            QueueEntryStatus::Unavailable => "unavailable",
        };
        let content = if entry.masked {
            "secret".to_string()
        } else {
            one_line(&entry.preview, TEXT_WIDTH)
        };
        out.add_row(vec![
            entry.entry_id.clone(),
            entry.position_label.clone(),
            status.into(),
            content,
        ]);
    }
    format!("{out}\n{collecting}")
}

pub fn transforms_table(transforms: &[TransformInfo]) -> String {
    let mut out = table(vec!["ID", "NAME", "DESCRIPTION"]);
    for info in transforms {
        out.add_row(vec![
            info.id.clone(),
            info.name.clone(),
            one_line(&info.description, TEXT_WIDTH),
        ]);
    }
    out.to_string()
}

pub fn pipelines_table(pipelines: &[Pipeline]) -> String {
    let live: Vec<&Pipeline> = pipelines
        .iter()
        .filter(|p| p.deleted_at.is_none())
        .collect();
    if live.is_empty() {
        return "no saved pipelines".into();
    }
    let mut out = table(vec!["ID", "NAME", "STEPS"]);
    for pipeline in live {
        let steps: Vec<&str> = pipeline
            .steps
            .iter()
            .filter(|step| step.enabled)
            .map(|step| step.transform_id.as_str())
            .collect();
        out.add_row(vec![
            pipeline.id.clone(),
            pipeline.name.clone(),
            one_line(&steps.join(" → "), TEXT_WIDTH),
        ]);
    }
    out.to_string()
}

pub fn rules_table(list: &RuleList) -> String {
    let mut out = table(vec!["ID", "NAME", "ON", "MATCHES", "PROBLEM"]);
    for rule in list.rules.iter().filter(|rule| rule.deleted_at.is_none()) {
        let problem = if rule.unsupported {
            "needs a newer version".to_string()
        } else {
            rule.error_badge.clone().unwrap_or_default()
        };
        out.add_row(vec![
            rule.id.clone(),
            one_line(&rule.name, TEXT_WIDTH),
            if rule.enabled { "yes" } else { "no" }.into(),
            rule.stats.match_count.to_string(),
            problem,
        ]);
    }
    out.to_string()
}

pub fn rule_trace_text(trace: &RuleTrace) -> String {
    let mut lines: Vec<String> = trace
        .steps
        .iter()
        .map(|step| {
            let result = match step.result {
                TraceResult::Matched => "matched",
                TraceResult::NotMatched => "did not match",
                TraceResult::Unknown => "could not tell",
                TraceResult::Skipped => "skipped",
                TraceResult::Error => "failed",
            };
            let mut line = format!("{}: {result}", step.rule_name);
            if !step.actions.is_empty() {
                line.push_str(&format!(" ({})", step.actions.join(", ")));
            }
            line
        })
        .collect();
    let mut outcome = Vec::new();
    if trace.skipped {
        outcome.push("not saved".to_string());
    }
    if trace.secret {
        outcome.push("secret".into());
    }
    if trace.hidden_from_integrations {
        outcome.push("hidden from integrations".into());
    }
    if let Some(after) = trace.expires_after_ms {
        outcome.push(format!("expires after {}s", after / 1000));
    }
    if !trace.tag_ids.is_empty() {
        outcome.push(format!("tagged {}", trace.tag_ids.join(", ")));
    }
    lines.push(if outcome.is_empty() {
        "result: saved as is".into()
    } else {
        format!("result: {}", outcome.join(", "))
    });
    lines.join("\n")
}

pub fn storage_text(footprint: &StorageFootprint) -> String {
    [
        ("history", footprint.history_bytes),
        ("files", footprint.file_bytes),
        ("cache", footprint.cache_bytes),
        ("backups", footprint.upgrade_backup_bytes),
        ("other", footprint.other_bytes),
    ]
    .iter()
    .map(|(label, bytes)| format!("{label:<12} {}", size_text(*bytes)))
    .collect::<Vec<_>>()
    .join("\n")
}

pub fn backups_table(backups: &[UpgradeBackupInfo], now_ms: i64) -> String {
    if backups.is_empty() {
        return "no pre-upgrade backups".into();
    }
    let mut out = table(vec!["AGE", "SIZE", "PATH"]);
    for backup in backups {
        out.add_row(vec![
            relative_time(backup.created_at_ms, now_ms),
            size_text(backup.size_bytes),
            backup.path.clone(),
        ]);
    }
    out.to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sizes_use_binary_units() {
        assert_eq!(size_text(512), "512 B");
        assert_eq!(size_text(1536), "1.5 KiB");
        assert_eq!(size_text(5 * 1024 * 1024 * 1024), "5.0 GiB");
    }
}
