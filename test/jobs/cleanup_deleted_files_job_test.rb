require "test_helper"
require "minitest/mock"

class CleanupDeletedFilesJobTest < ActiveSupport::TestCase
  Status = Struct.new(:success?)

  setup do
    @backup = backups(:daily_backup)
    @commands = []
  end

  test "purges only the date folders older than the retention period" do
    expired = (@backup.retention_days + 1).days.ago.to_date
    last_kept = @backup.retention_days.days.ago.to_date

    perform_with_folders "#{expired}/\n#{last_kept}/\n#{Date.current}/\n"

    assert_equal [ "#{deleted_path(@backup)}/#{expired}" ], purged_paths(@backup)
  end

  test "never deletes by the age of the files" do
    perform_with_folders "#{1.year.ago.to_date}/\n"

    assert_equal %w[ lsf purge ], @commands.map(&:second).uniq.sort
    assert @commands.none? { |command| command.include?("--min-age") }
  end

  test "leaves folders that aren't dates alone" do
    perform_with_folders "photos/\n2020-01-01-old/\nold-2020-01-01/\n"

    assert_empty purged_paths(@backup)
  end

  test "skips folders named like a date that doesn't exist" do
    perform_with_folders "2020-13-45/\n2020-01-01/\n"

    assert_equal [ "#{deleted_path(@backup)}/2020-01-01" ], purged_paths(@backup)
  end

  test "goes on with the other backups when one fails" do
    capture = lambda do |*command|
      @commands << command
      raise Errno::EIO if @commands.one?
      [ "2020-01-01/\n", "", Status.new(true) ]
    end

    Open3.stub(:capture3, capture) { CleanupDeletedFilesJob.new.perform }

    assert_equal Backup.enabled.count - 1, @commands.count { |command| command.second == "purge" }
  end

  test "purges nothing when the folders can't be listed" do
    perform_with_folders "2020-01-01/\n", success: false

    assert_empty purged_paths(@backup)
  end

  test "skips disabled backups" do
    perform_with_folders "2020-01-01/\n"

    listed = @commands.select { |command| command.second == "lsf" }.map(&:third)
    assert_equal Backup.enabled.map { |backup| deleted_path(backup) }.sort, listed.sort
  end

  private
    def perform_with_folders(folders, success: true)
      capture = lambda do |*command|
        @commands << command
        [ folders, "", Status.new(success) ]
      end

      Open3.stub(:capture3, capture) { CleanupDeletedFilesJob.new.perform }
    end

    def purged_paths(backup)
      @commands.select { |command| command.second == "purge" }.map(&:third).select { |path| path.start_with?("#{deleted_path(backup)}/") }
    end

    def deleted_path(backup)
      backup.deleted_rclone_base_path("destination")
    end
end
