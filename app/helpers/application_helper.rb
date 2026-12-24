module ApplicationHelper
  # The gem reads and parses the file on every call, and a list has many.
  ICONS = Hash.new do |icons, (name, options)|
    icons[[ name, options ]] = Heroicons::Icon.render(name: name, variant: :micro, options: options.dup, path_options: {}).to_s.html_safe
  end

  STATUSES = {
    "success" => { label: "Success", icon: "check-circle", fill: "fill-success" },
    "failed" => { label: "Failed", icon: "x-circle", fill: "fill-failed" },
    "running" => { label: "Running" },
    "cancelled" => { label: "Cancelled", icon: "minus-circle", fill: "fill-muted" },
    "skipped" => { label: "Skipped", icon: "minus-circle", fill: "fill-faint" },
    "pending" => { label: "Pending", icon: "clock", fill: "fill-faint" },
    "disabled" => { label: "Disabled", icon: "pause-circle", fill: "fill-faint" }
  }.freeze

  # The title, its trail and its actions, above every page.
  def page_header(title, heading: title, crumbs: {}, mono: false, meta: nil, &block)
    content_for :title, title
    content_for :header, render("shared/page_header", heading: heading, crumbs: crumbs, mono: mono, meta: meta, actions: (capture(&block) if block))
  end

  def nav_link(label, path)
    current = request.path.start_with?(path) || (path == backups_path && request.path == root_path)
    link_to label, path, aria: { current: ("page" if current) },
      class: "rounded-md px-2.5 py-1.5 text-sm font-medium whitespace-nowrap text-muted hover:bg-hover hover:text-ink focus-visible:outline-2 focus-visible:outline-blue-500 aria-[current]:bg-fill aria-[current]:text-ink"
  end

  # Heroicons' 16px set.
  def icon(name, klass = "fill-current", **attributes)
    ICONS[[ name, { class: "size-4 shrink-0 #{klass}", "aria-hidden": true, **attributes } ]]
  end

  def status_icon(status)
    if status.to_s == "running"
      tag.span class: "grid size-4 shrink-0 place-items-center", aria: { hidden: true } do
        tag.span class: "size-3.5 animate-spin rounded-full border-2 border-running/30 border-t-running motion-reduce:animate-pulse"
      end
    else
      icon(*STATUSES.fetch(status.to_s).values_at(:icon, :fill))
    end
  end

  # A status is never color alone: its icon has a shape of its own, and a label follows.
  def status_mark(status, label: nil)
    tag.span class: "inline-flex items-center gap-1.5 whitespace-nowrap" do
      safe_join [ status_icon(status), label || STATUSES.fetch(status.to_s)[:label] ]
    end
  end

  # "18h ago", with the full date on hover.
  def time_ago(time)
    time_tag time, "#{short_distance(Time.current - time)} ago", title: full_time(time)
  end

  def time_until(time)
    time_tag time, "in #{short_distance(time - Time.current)}", title: full_time(time)
  end

  def full_time(time)
    time.strftime("%b %-d, %Y, %-l:%M %p %Z")
  end

  def short_distance(seconds)
    case seconds
    when ...1.minute then "#{seconds.to_i.clamp(1..)}s"
    when ...1.hour then "#{(seconds / 1.minute).to_i}m"
    when ...1.day then "#{(seconds / 1.hour).to_i}h"
    when ...60.days then "#{(seconds / 1.day).to_i}d"
    when ...1.year then "#{(seconds / 1.month).to_i}mo"
    else "#{(seconds / 1.year).to_i}y"
    end
  end

  def format_bytes(bytes)
    return "—" unless bytes

    if bytes >= 1_000_000_000_000
      format("%.2f TB", bytes / 1_000_000_000_000.0)
    elsif bytes >= 1_000_000_000
      format("%.2f GB", bytes / 1_000_000_000.0)
    elsif bytes >= 1_000_000
      format("%.2f MB", bytes / 1_000_000.0)
    elsif bytes >= 1_000
      format("%.2f KB", bytes / 1_000.0)
    else
      "#{bytes} B"
    end
  end

  def format_duration(seconds)
    return "—" unless seconds

    hours = (seconds / 3600).floor
    minutes = ((seconds % 3600) / 60).floor
    secs = (seconds % 60).floor

    if hours > 0
      "#{hours}h #{minutes}m"
    elsif minutes > 0
      "#{minutes}m #{secs}s"
    else
      "#{secs}s"
    end
  end
end
