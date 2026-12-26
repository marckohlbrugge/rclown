require "open3"

class CleanupDeletedFilesJob < ApplicationJob
  queue_as :backups

  def perform
    Backup.enabled.find_each do |backup|
      cleanup_deleted_files(backup)
    rescue => e
      Rails.logger.error "[CleanupDeletedFilesJob] Failed for backup ##{backup.id}: #{e.class}: #{e.message}"
    end
  end

  private
    def cleanup_deleted_files(backup)
      config_file = generate_config(backup)
      deleted_path = backup.deleted_rclone_base_path("destination")

      purge_expired_folders(config_file, deleted_path, backup.retention_days)
    ensure
      cleanup_config(config_file)
    end

    def generate_config(backup)
      provider = backup.destination_storage.provider

      Tempfile.new([ "rclone", ".conf" ]).tap do |file|
        file.write(provider.rclone_config_section("destination"))
        file.flush
      end
    end

    # Deleted files keep the modification time they had in the source, so their own age says
    # nothing about when they were deleted. The name of the date folder does.
    def purge_expired_folders(config_file, path, retention_days)
      date_folders(config_file, path).each do |date|
        purge(config_file, "#{path}/#{date.iso8601}") if date < retention_days.days.ago.to_date
      end
    end

    def date_folders(config_file, path)
      stdout, stderr, status = Open3.capture3("rclone", "lsf", path, "--dirs-only", "--config", config_file.path)

      unless status.success?
        Rails.logger.warn "[CleanupDeletedFilesJob] Failed to list #{path}: #{stderr}"
        return []
      end

      stdout.scan(/^\d{4}-\d{2}-\d{2}(?=\/$)/).filter_map { |name| Date.iso8601(name) if Date.valid_date?(*name.split("-").map(&:to_i)) }
    end

    def purge(config_file, path)
      _stdout, stderr, status = Open3.capture3("rclone", "purge", path, "--config", config_file.path)

      unless status.success?
        Rails.logger.warn "[CleanupDeletedFilesJob] Failed to purge #{path}: #{stderr}"
      end
    end

    def cleanup_config(config_file)
      return unless config_file

      config_file.close
      config_file.unlink
    rescue => e
      Rails.logger.warn "[CleanupDeletedFilesJob] Failed to cleanup config: #{e.message}"
    end
end
