require "test_helper"
require "minitest/mock"

class Rclone::ExecutorTest < ActiveSupport::TestCase
  test "excludes .deleted when syncing to the bucket root" do
    command = build_command(backups(:daily_backup))

    assert_equal "/.deleted/**", command[command.index("--exclude") + 1]
  end

  test "does not exclude .deleted when syncing to a destination path" do
    command = build_command(backups(:weekly_backup))

    assert_not_includes command, "--exclude"
  end

  test "fails the run when a size can't be read" do
    [ [ nil ], [ { count: 1, bytes: 1 }, nil ] ].each do |sizes|
      result, run = run_with_fake_rclone("exit 0", sizes: sizes)

      assert_not result[:success]
      assert_match "[VERIFY] FAILED", run.raw_log
    end
  end

  test "succeeds when the sizes match" do
    result, = run_with_fake_rclone("exit 0", sizes: [ { count: 1, bytes: 1 }, { count: 1, bytes: 1 } ])

    assert result[:success]
  end

  test "stops rclone when the time limit passes" do
    started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    result, run = run_with_fake_rclone("exec sleep 20", timeout: 1.second)

    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at, :<, 10
    assert_equal({ success: false, exit_code: -2 }, result)
    assert_match "timed out", run.raw_log
    assert_not run.process_running?
  end

  test "kills rclone when it doesn't stop by itself" do
    result, run = run_with_fake_rclone("trap '' TERM; while :; do sleep 0.1; done", timeout: 1.second, grace_period: 1.second)

    assert_equal(-2, result[:exit_code])
    assert_not run.process_running?
  end

  private
    def run_with_fake_rclone(script, sizes: [], timeout: Rclone::Executor::TIMEOUT, grace_period: Rclone::TimeLimit::GRACE_PERIOD)
      run = backups(:weekly_backup).runs.create!(status: :running)
      executor = Rclone::Executor.new(run)
      checker = Struct.new(:sizes) { def check = sizes.shift }.new(sizes.dup)

      executor.stub(:build_command, [ "/bin/sh", "-c", script ]) do
        Rclone::SizeChecker.stub(:new, ->(*, **) { checker }) do
          stub_const(Rclone::Executor, :TIMEOUT, timeout) do
            stub_const(Rclone::TimeLimit, :GRACE_PERIOD, grace_period) { [ executor.run, run ] }
          end
        end
      end
    end

    def build_command(backup)
      run = backup.runs.build(dry_run: true)
      config_file = Tempfile.new([ "rclone", ".conf" ])
      Rclone::Executor.new(run).send(:build_command, config_file)
    ensure
      config_file&.close!
    end
end
