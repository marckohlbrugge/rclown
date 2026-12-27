module BackupsHelper
  # A day counts as backed up when any of its runs succeeded.
  DAY_STATUSES = %w[success running failed cancelled].freeze
  TICKS = { "success" => "tick tick-success", "running" => "tick tick-running", "failed" => "tick tick-failed", "cancelled" => "tick tick-cancelled" }.freeze

  LOG_ERROR = /\b(?:ERROR|CRITICAL)\s*:|Failed to |Ruby Error:|Verification failed/
  LOG_NOTICE = /\bNOTICE\s*:|\A=== /

  def backups_headline(statuses)
    failed, running, healthy = statuses.count("failed"), statuses.count("running"), statuses.count("success")
    scheduled = statuses.count { |status| status != "disabled" }

    if failed > 0
      "#{pluralize(failed, "backup")} failed #{failed == 1 ? "its" : "their"} last run"
    elsif running > 0
      "#{pluralize(running, "backup")} running"
    elsif scheduled.zero?
      "All backups are disabled"
    elsif healthy.zero?
      "Waiting for the first run"
    elsif healthy < scheduled
      "#{healthy} of #{scheduled} backups succeeded on their last run"
    elsif healthy == 1
      "Your backup succeeded on its last run"
    else
      "All #{healthy} backups succeeded on their last run"
    end
  end

  def day_status(runs)
    DAY_STATUSES.find { |status| runs.any? { |run| run.status == status } }
  end

  def day_tick(runs)
    TICKS.fetch(day_status(runs), "tick")
  end

  def day_title(day, runs)
    outcome = runs.any? ? runs.map(&:status).tally.map { |status, count| count > 1 ? "#{count} #{status}" : status }.to_sentence : "no run"
    "#{day.strftime("%a, %b %-d")}: #{outcome}"
  end

  def history_summary(days)
    counts = days.map { |_day, runs| day_status(runs) || "without a run" }.tally
    "Last #{days.size} days: " + counts.map { |status, count| "#{count} #{status}" }.to_sentence
  end

  def next_run(backup)
    if !backup.enabled?
      tag.span "Disabled", class: "text-faint"
    elsif backup.next_run_at.past?
      "Due now"
    else
      time_until backup.next_run_at
    end
  end

  # "wip-files → rclown-backups", with the paths inside each bucket when the backup has them.
  def backup_name(backup)
    safe_join [
      storage_with_path(backup.source_storage, backup.source_path),
      tag.span("→", class: "text-faint"),
      tag.span(storage_with_path(backup.destination_storage, backup.destination_path), class: "text-muted")
    ], " "
  end

  def storage_with_path(storage, path)
    safe_join [ storage.name, (tag.span(breakable_path(path), class: "font-normal text-muted") if path.present?) ]
  end

  # A path inside a bucket, with its leading slash. It may wrap after a slash, so a long one doesn't break inside a name.
  def breakable_path(path)
    safe_join path.split("/").flat_map { |part| [ "/", tag.wbr, part ] }
  end

  # The log as text, with the lines that matter set apart. Runs of plain lines stay one text node.
  def highlighted_log(log)
    chunks = log.each_line.chunk do |line|
      if line.match?(LOG_ERROR) then :error
      elsif line.match?(LOG_NOTICE) then :notice
      else :plain
      end
    end

    safe_join(chunks.map do |level, lines|
      case level
      when :error then tag.span(lines.join, class: "text-failed")
      when :notice then tag.span(lines.join, class: "font-medium text-ink")
      else lines.join
      end
    end)
  end
end
