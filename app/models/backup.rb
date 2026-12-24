class Backup < ApplicationRecord
  include Executable, Schedulable, Enableable, Cancellable

  HISTORY_DAYS = 30

  enum :comparison_mode, { default: 0, size_only: 1, checksum: 2 }

  belongs_to :source_storage, class_name: "Storage"
  belongs_to :destination_storage, class_name: "Storage"

  has_many :runs, class_name: "BackupRun", dependent: :destroy
  has_many :recent_runs, -> { where(dry_run: false, created_at: (HISTORY_DAYS - 1).days.ago.beginning_of_day..).order(:created_at) }, class_name: "BackupRun"

  validate :source_and_destination_differ
  validate :source_storage_allows_source_usage
  validate :destination_storage_allows_destination_usage

  before_validation :generate_name, if: -> { name.blank? && source_storage && destination_storage }

  # Running, disabled, or how the last run ended. Dry runs don't count: they copy nothing.
  def status
    if running?
      "running"
    elsif !enabled?
      "disabled"
    else
      runs.completed.where(dry_run: false).order(finished_at: :desc).pick(:status) || "pending"
    end
  end

  # The last 30 days, oldest first, each with the runs started that day.
  def daily_runs
    runs_by_day = recent_runs.group_by { |run| run.created_at.to_date }
    (HISTORY_DAYS - 1).days.ago.to_date.upto(Date.current).map { |day| [ day, runs_by_day.fetch(day, []) ] }
  end

  # Path methods for rclone commands
  def source_rclone_path(remote_name = "source")
    build_rclone_path(source_storage.bucket_name, source_path, remote_name)
  end

  def destination_rclone_path(remote_name = "destination")
    build_rclone_path(destination_storage.bucket_name, destination_path, remote_name)
  end

  def deleted_rclone_path(remote_name = "destination", date: Date.current)
    # Place .deleted at bucket root with backup ID and date folder to:
    # 1. Avoid overlap with destination (rclone requirement)
    # 2. Isolate deleted files per backup (different retention periods)
    # 3. Organize by date for easy browsing and cleanup
    parts = [ ".deleted", "backups", id.to_s, date.iso8601 ]
    parts << destination_path if destination_path.present?
    build_rclone_path(destination_storage.bucket_name, parts.join("/"), remote_name)
  end

  def deleted_rclone_base_path(remote_name = "destination")
    # Base path for cleanup - without date, so we can clean all date folders
    parts = [ ".deleted", "backups", id.to_s ]
    build_rclone_path(destination_storage.bucket_name, parts.join("/"), remote_name)
  end

  # Full paths for display
  def source_full_path
    source_path.present? ? "#{source_storage.bucket_name}/#{source_path}" : source_storage.bucket_name
  end

  def destination_full_path
    destination_path.present? ? "#{destination_storage.bucket_name}/#{destination_path}" : destination_storage.bucket_name
  end

  def latest_size
    runs.where.not(source_bytes: nil).order(created_at: :desc).pick(:source_bytes)
  end

  def formatted_size
    bytes = latest_size
    return nil unless bytes

    if bytes >= 1_000_000_000
      format("%.2f GB", bytes / 1_000_000_000.0)
    elsif bytes >= 1_000_000
      format("%.2f MB", bytes / 1_000_000.0)
    elsif bytes >= 1_000
      format("%.2f KB", bytes / 1_000.0)
    else
      "#{bytes} B"
    end
  end

  def chart_data(days: 30)
    successful_runs = runs.successful
      .where(dry_run: false)
      .where("started_at >= ?", days.days.ago)
      .where.not(source_bytes: nil)
      .order(:started_at)

    successful_runs.map do |run|
      {
        date: run.started_at,
        size_bytes: run.source_bytes,
        duration_seconds: run.duration&.to_i
      }
    end
  end

  def chart_stats(data = chart_data)
    return nil if data.empty?

    sizes = data.map { |d| d[:size_bytes] }.compact
    durations = data.map { |d| d[:duration_seconds] }.compact

    {
      size: {
        latest: sizes.last,
        min: sizes.min,
        max: sizes.max,
        avg: sizes.any? ? (sizes.sum.to_f / sizes.size).round : nil
      },
      duration: {
        latest: durations.last,
        min: durations.min,
        max: durations.max,
        avg: durations.any? ? (durations.sum.to_f / durations.size).round : nil
      }
    }
  end

  private
    def build_rclone_path(bucket_name, path, remote_name)
      path.present? ? "#{remote_name}:#{bucket_name}/#{path}" : "#{remote_name}:#{bucket_name}"
    end

    def generate_name
      self.name = "#{source_storage.name} → #{destination_storage.name}"
    end

    def source_and_destination_differ
      if source_storage_id.present? && source_storage_id == destination_storage_id
        errors.add(:destination_storage, "must be different from source")
      end
    end

    def source_storage_allows_source_usage
      if source_storage.present? && !source_storage.available_as_source?
        errors.add(:source_storage, "is restricted to destination-only usage")
      end
    end

    def destination_storage_allows_destination_usage
      if destination_storage.present? && !destination_storage.available_as_destination?
        errors.add(:destination_storage, "is restricted to source-only usage")
      end
    end
end
