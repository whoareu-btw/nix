#!/usr/bin/env ruby
# frozen_string_literal: true

require "io/console"
require "pathname"
require "socket"

DIR = Pathname.new(__FILE__).realpath.dirname
SRC = DIR / "nix"
DEST = Pathname.new("/etc/nixos")

class CommandError < StandardError
  attr_reader :exit_code

  def initialize(cmd, exit_code)
    @exit_code = exit_code
    super("Command `#{cmd.join(' ')}` failed with exit code #{exit_code}")
  end
end

class InUI
  ME_IT = [
    { key: :all,  label: "Copy dots and Rebuild switch", desc: "Sync ./nix -> /etc/nixos and run nixos-rebuild switch" },
    { key: :copy, label: "Copy dots only",               desc: "Sync ./nix -> /etc/nixos" },
    { key: :quit, label: "Quit",                         desc: "Exit installer"}
  ].freeze

  AL_DS_ON  = "\e[?1049h"
  AL_DS_OFF = "\e[?1049l"
  CS_HIDE   = "\e[?25l"
  CS_SHOW   = "\e[?25h"
  CL_DS     = "\e[2J\e[H"

  RS = "\e[0m"
  BD = "\e[1m"
  DM = "\e[2m"
  CN = "\e[36m"
  GN = "\e[32m"
  YW = "\e[33m"
  RD = "\e[31m"

  def initialize(flake_host)
    @flake_host = flake_host
    @selected = 0
    @in_tui = false
  end

  def run
    loop do
      action = select_menu_action
      break if action == :quit

      execute_action(action)
    end
  ensure
    exit_tui
  end

  private
  
  def enter_tui
    return if @in_tui

    print "#{AL_DS_ON}#{CS_HIDE}"
    $stdout.flush
    @in_tui = true
  end

  def exit_tui
    return unless @in_tui

    print "#{CS_SHOW}#{AL_DS_OFF}"
    $stdout.flush
    @in_tui = false
  end

  def select_menu_action
    enter_tui
    $stdin.raw do
      loop do
        render
        case (key = read_key)
        when :up, "k"
          @selected = (@selected - 1) % ME_IT.size
        when :down, "j"
          @selected = (@selected + 1) % ME_IT.size
        when "1", "2", "3"
          @selected = key.to_i - 1
          return ME_IT[@selected][:key]
        when :enter
          return ME_IT[@selected][:key]
        when "q", :ctrl_c, :eof
          return :quit
        end
      end
    end
  end

  def render
    src_stat = if SRC.exist?
                 "#{GN}READY#{RS} (#{SRC})"
               else
                 "#{RD}MISSING#{RS} (#{SRC})"
               end
    buf = +CL_DS
    buf << "#{BD}#{CN}NixOS Dotfile Installer#{RS}\r\n"
    buf << "#{DM}#{'-' * 54}#{RS}\r\n"
    buf << "  Source  : #{src_stat}\r\n"
    buf << "  Target  : #{BD}#{DEST}##{@flake_host}#{RS}\r\n"
    buf << "#{DM}#{'-' * 54}#{RS}\r\n"

    ME_IT.each_with_index do |item, idx|
      if idx == @selected
        buf << "  #{CN}#{BD}> [#{idx + 1}] #{item[:label]}#{RS}\r\n"
        buf << "      #{DM}#{item[:desc]}#{RS}\r\n"
      else
        buf << "    [#{idx + 1}] #{item[:label]}\r\n"
      end
    end

    buf << "\r\n#{DM}#{'-' * 54}#{RS}\r\n"
    buf << "#{DM}[↑ /↓ or j / k] Move [Enter/1-3] Select  [q] Quit#{RS}\r\n"

    print buf
    $stdout.flush
  end

  def read_key
    ch = $stdin.getc
    return :eof if ch.nil?
    return :ctrl_c if ch == "\x03"
    return :enter if ch == "\r" || ch == "\n"

    if ch == "\e"
      return :esc unless IO.select([$stdin], nil, nil, 0.05)

      seq = $stdin.read_nonblock(2, exception: false)
      return :up if seq == "[A"
      return :down if seq == "[B"
      return :esc
    end

    ch
  end

  def execute_action(action)
    exit_tui

    case action
    when :all
      cpDot && rebSys
      pause_and_return
    when :copy
      cpDot
      pause_and_return
    end
  end

  def cpDot
    puts "#{BD}==> Copying NixOS configuration ...#{RS}"
    unless SRC.exist?
      warn "#{YW}Skipped: Source directory not found (#{SRC})#{RS}"
      return false
    end

    run!("sudo", "cp", "-r", "#{SRC}/.", DEST.to_s)
    puts "#{GN}Copied NixOS dots -> #{DEST}#{RS}"
    true
  end

  def rebSys
    flake_target = "#{DEST}##{@flake_host}"
    puts "\n#{BD}==> Rebuilding NixOS (#{flake_target})...#{RS}"
    run!("sudo", "nixos-rebuild", "switch", "--flake", flake_target)
    puts "#{GN}Rebuid complete!#{RS}"
  end

  def pause_and_return
    print "\n#{DM}Press Enter to return to menu ...#{RS}"
    $stdout.flush
    $stdin.gets
  end

  def run!(*cmd)
    system(*cmd) || raise(CommandError.new(cmd, $?&.exitstatus || 1))
  end
end

if __FILE__ == $PROGRAM_NAME
  flake_host = ARGV.fetch(0) { Socket.gethostname }

  begin
    InUI.new(flake_host).run
  rescue CommandError => err
    warn "\nCommand failed with exit code #{err.exit_code}."
    exit err.exit_code
  rescue Interrupt
    puts "\nCancelled."
    exit 130
  end
end
