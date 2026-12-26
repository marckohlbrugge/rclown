require "test_helper"
require "minitest/mock"

class Rclone::SizeCheckerTest < ActiveSupport::TestCase
  setup do
    @config_file = Tempfile.new([ "rclone", ".conf" ])
    @config_file.write("[remote]\ntype = s3\n")
    @config_file.flush
    @rclone_path = "source:my-source-bucket"
  end

  teardown do
    @config_file.close
    @config_file.unlink
  end

  test "parses valid JSON response" do
    json_output = '{"count": 123, "bytes": 456789}'
    mock_status = MockStatus.new(true)

    Rclone::TimeLimit.stub :capture3, [ json_output, "", mock_status ] do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path)
      result = checker.check

      assert_equal 123, result[:count]
      assert_equal 456789, result[:bytes]
    end
  end

  test "returns nil on command failure" do
    mock_status = MockStatus.new(false)

    Rclone::TimeLimit.stub :capture3, [ "", "error message", mock_status ] do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path)
      result = checker.check

      assert_nil result
    end
  end

  test "returns nil on invalid JSON" do
    mock_status = MockStatus.new(true)

    Rclone::TimeLimit.stub :capture3, [ "not valid json", "", mock_status ] do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path)
      result = checker.check

      assert_nil result
    end
  end

  test "uses provided rclone path in command" do
    json_output = '{"count": 1, "bytes": 100}'
    mock_status = MockStatus.new(true)
    captured_command = nil

    capture_stub = lambda do |*command, **|
      captured_command = command
      [ json_output, "", mock_status ]
    end

    Rclone::TimeLimit.stub :capture3, capture_stub do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: "source:my-bucket/path")
      checker.check

      assert_includes captured_command, "source:my-bucket/path"
    end
  end

  test "builds correct command with config file" do
    json_output = '{"count": 1, "bytes": 100}'
    mock_status = MockStatus.new(true)
    captured_command = nil

    capture_stub = lambda do |*command, **|
      captured_command = command
      [ json_output, "", mock_status ]
    end

    Rclone::TimeLimit.stub :capture3, capture_stub do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path)
      checker.check

      assert_equal "rclone", captured_command[0]
      assert_equal "size", captured_command[1]
      assert_includes captured_command, "--json"
      assert_includes captured_command, "--config"
      assert_includes captured_command, @config_file.path
    end
  end

  test "includes exclude flags when excludes provided" do
    json_output = '{"count": 1, "bytes": 100}'
    mock_status = MockStatus.new(true)
    captured_command = nil

    capture_stub = lambda do |*command, **|
      captured_command = command
      [ json_output, "", mock_status ]
    end

    Rclone::TimeLimit.stub :capture3, capture_stub do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path, excludes: ".deleted/**")
      checker.check

      assert_includes captured_command, "--exclude"
      assert_includes captured_command, ".deleted/**"
    end
  end

  test "includes multiple exclude flags for array of excludes" do
    json_output = '{"count": 1, "bytes": 100}'
    mock_status = MockStatus.new(true)
    captured_command = nil

    capture_stub = lambda do |*command, **|
      captured_command = command
      [ json_output, "", mock_status ]
    end

    Rclone::TimeLimit.stub :capture3, capture_stub do
      checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path, excludes: [ ".deleted/**", ".tmp/**" ])
      checker.check

      exclude_indices = captured_command.each_index.select { |i| captured_command[i] == "--exclude" }
      assert_equal 2, exclude_indices.size
      assert_includes captured_command, ".deleted/**"
      assert_includes captured_command, ".tmp/**"
    end
  end

  test "stops rclone and returns nil when the time limit passes" do
    checker = Rclone::SizeChecker.new(@config_file, rclone_path: @rclone_path)

    stub_const(Rclone::SizeChecker, :TIMEOUT, 1.second) do
      checker.stub(:build_command, [ "/bin/sh", "-c", "exec sleep 20" ]) do
        assert_nil Timeout.timeout(10) { checker.check }
      end
    end
  end

  private
    MockStatus = Struct.new(:success) do
      def success?
        success
      end
    end
end
