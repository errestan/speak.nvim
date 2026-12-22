local vim_mock = require("helpers.vim_mock")
vim_mock.install()

local config = require("speak.config")
local speech = require("speak.speech")

describe("speech", function()
  before_each(function()
    -- Forget any queue, running job or pending --stop from the previous test.
    speech._reset()
    vim_mock.reset()
    config.setup({})
  end)

  describe("speak", function()
    it("does nothing for empty text", function()
      speech.speak("")
      assert.is_nil(vim_mock.last_jobstart)
    end)

    it("does nothing for nil text", function()
      speech.speak(nil)
      assert.is_nil(vim_mock.last_jobstart)
    end)

    it("calls spd-say with --wait and the text", function()
      speech.speak("hello world")
      local cmd = vim_mock.last_jobstart
      assert.is_not_nil(cmd)
      assert.equals("spd-say", cmd[1])
      assert.equals("--wait", cmd[2])
      assert.equals("hello world", cmd[#cmd])
    end)

    it("includes --rate when configured", function()
      config.setup({ rate = 30 })
      speech.speak("test")
      assert.is_not_nil(vim_mock.last_jobstart)
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--rate=30"))
    end)

    it("includes --pitch when configured", function()
      config.setup({ pitch = -20 })
      speech.speak("test")
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--pitch=-20"))
    end)

    it("includes --volume when configured", function()
      config.setup({ volume = 75 })
      speech.speak("test")
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--volume=75"))
    end)

    it("includes --language when configured", function()
      config.setup({ language = "de" })
      speech.speak("test")
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--language=de"))
    end)

    it("includes --output-module when configured", function()
      config.setup({ output_module = "espeak-ng" })
      speech.speak("test")
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--output-module=espeak-ng"))
    end)

    it("includes --voice-type when configured", function()
      config.setup({ voice = "MALE1" })
      speech.speak("test")
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--voice-type=male1"))
    end)

    it("omits flags for unconfigured options", function()
      speech.speak("test")
      local cmd = vim_mock.last_jobstart
      for _, arg in ipairs(cmd) do
        assert.is_falsy(arg:match("^%-%-rate"))
        assert.is_falsy(arg:match("^%-%-pitch"))
        assert.is_falsy(arg:match("^%-%-volume"))
      end
    end)

    it("inserts -- before the text so leading-dash text is not parsed as flags", function()
      speech.speak("--stop")
      local cmd = vim_mock.last_jobstart
      assert.equals("--stop", cmd[#cmd])
      assert.equals("--", cmd[#cmd - 1])
    end)

    it("always places text as the last argument", function()
      config.setup({ rate = 10, pitch = 5, volume = 20, language = "en" })
      speech.speak("spoken text")
      local cmd = vim_mock.last_jobstart
      assert.equals("spoken text", cmd[#cmd])
    end)
  end)

  describe("error handling", function()
    it("notifies when jobstart fails to start", function()
      vim_mock.jobstart_return = -1
      speech.speak("test")
      assert.equals(1, #vim_mock.notifications)
      assert.equals(vim.log.levels.ERROR, vim_mock.notifications[1].level)
    end)

    it("notifies instead of raising when jobstart throws (e.g. E903)", function()
      vim_mock.jobstart_error = "Vim:E903: Process failed to start: argument list too long"
      assert.has_no.errors(function()
        speech.speak("test")
      end)
      assert.equals(1, #vim_mock.notifications)
      assert.truthy(vim_mock.notifications[1].msg:match("E903"))
    end)

    it("does not notify on a successful (zero) exit", function()
      speech.speak("test")
      vim_mock.last_jobstart_opts.on_exit(0, 0)
      assert.equals(0, #vim_mock.notifications)
    end)

    it("notifies with buffered stderr on a non-zero exit", function()
      speech.speak("test")
      local opts = vim_mock.last_jobstart_opts
      opts.on_stderr(0, { "boom", "" })
      opts.on_exit(0, 1)
      assert.equals(1, #vim_mock.notifications)
      assert.truthy(vim_mock.notifications[1].msg:match("code 1"))
      assert.truthy(vim_mock.notifications[1].msg:match("boom"))
    end)
  end)

  describe("split", function()
    it("returns short text as a single chunk", function()
      assert.same({ "hello world" }, speech.split("hello world", 100))
    end)

    it("returns no chunks for whitespace-only text", function()
      assert.same({}, speech.split("   \n  ", 100))
    end)

    it("keeps every chunk within the limit", function()
      local words = {}
      for i = 1, 500 do
        words[i] = "word" .. i
      end
      for _, chunk in ipairs(speech.split(table.concat(words, " "), 64)) do
        assert.is_true(#chunk <= 64)
      end
    end)

    it("breaks at whitespace without splitting or losing words", function()
      local words = {}
      for i = 1, 500 do
        words[i] = "word" .. i
      end
      local text = table.concat(words, " ")
      local chunks = speech.split(text, 64)
      assert.is_true(#chunks > 1)
      assert.equals(text, table.concat(chunks, " "))
    end)

    it("hard-splits a run with no whitespace", function()
      local chunks = speech.split(string.rep("a", 250), 100)
      assert.same({ string.rep("a", 100), string.rep("a", 100), string.rep("a", 50) }, chunks)
    end)

    it("never splits a multibyte UTF-8 character", function()
      -- "é" is two bytes, so a 101-byte limit falls in the middle of one.
      local text = string.rep("é", 200)
      local chunks = speech.split(text, 101)
      for _, chunk in ipairs(chunks) do
        assert.is_true(#chunk <= 101)
        assert.equals(0, #chunk % 2)
      end
      assert.equals(text, table.concat(chunks))
    end)
  end)

  describe("long text", function()
    it("never passes a single argument above the chunk limit", function()
      local text = string.rep("lorem ipsum dolor sit amet ", 10000) -- ~270 KB
      speech.speak(text)
      local starts = 0
      -- Drive the queue: each successful exit starts the next chunk.
      while true do
        local job = vim_mock.jobstarts[#vim_mock.jobstarts]
        if not job or starts == #vim_mock.jobstarts then
          break
        end
        starts = #vim_mock.jobstarts
        assert.is_true(#job.cmd[#job.cmd] <= speech.max_chunk)
        job.opts.on_exit(0, 0)
      end
      assert.is_true(starts > 1)
      assert.is_false(speech.is_speaking())
    end)
  end)

  describe("queue", function()
    it("runs one spd-say at a time, starting the next on exit", function()
      speech.speak("first")
      speech.speak("second")
      assert.equals(1, #vim_mock.jobstarts)
      assert.equals("first", vim_mock.jobstarts[1].cmd[#vim_mock.jobstarts[1].cmd])

      vim_mock.jobstarts[1].opts.on_exit(0, 0)
      assert.equals(2, #vim_mock.jobstarts)
      assert.equals("second", vim_mock.jobstarts[2].cmd[#vim_mock.jobstarts[2].cmd])

      vim_mock.jobstarts[2].opts.on_exit(0, 0)
      assert.is_false(speech.is_speaking())
    end)

    it("drops queued chunks after a failure instead of repeating the error", function()
      speech.speak("first")
      speech.speak("second")
      vim_mock.jobstarts[1].opts.on_exit(0, 1)
      assert.equals(1, #vim_mock.jobstarts)
      assert.equals(1, #vim_mock.notifications)
      assert.is_false(speech.is_speaking())
    end)

    it("drops queued chunks when jobstart fails", function()
      vim_mock.jobstart_return = -1
      speech.speak("first")
      speech.speak("second")
      assert.equals(2, #vim_mock.notifications)
      assert.is_false(speech.is_speaking())
    end)
  end)

  describe("interrupt", function()
    it("queues new speech by default", function()
      speech.speak("first")
      speech.speak("second")
      assert.equals(0, #vim_mock.jobstops)
      assert.equals(1, #vim_mock.jobstarts)
    end)

    it("stops current speech and drops the queue before speaking", function()
      config.setup({ interrupt = true })
      speech.speak("first")
      speech.speak("queued")
      speech.speak("new")
      -- "queued" interrupted "first" and was itself interrupted by "new".
      assert.equals(1, #vim_mock.jobstops)
      local stop_jobs = {}
      for _, job in ipairs(vim_mock.jobstarts) do
        if job.cmd[2] == "--stop" then
          table.insert(stop_jobs, job)
        end
      end
      assert.equals(2, #stop_jobs)

      for _, job in ipairs(stop_jobs) do
        job.opts.on_exit(0, 0)
      end
      local last = vim_mock.last_jobstart
      assert.equals("new", last[#last])
    end)

    it("does not send --stop when nothing is playing", function()
      config.setup({ interrupt = true })
      speech.speak("first")
      assert.equals(1, #vim_mock.jobstarts)
      assert.equals("first", vim_mock.last_jobstart[#vim_mock.last_jobstart])
    end)
  end)

  describe("stop", function()
    it("calls spd-say --stop", function()
      speech.stop()
      local cmd = vim_mock.last_jobstart
      assert.is_not_nil(cmd)
      assert.equals("spd-say", cmd[1])
      assert.equals("--stop", cmd[2])
    end)

    it("clears queued speech and kills the running job", function()
      speech.speak("first")
      speech.speak("second")
      local first = vim_mock.jobstarts[1]
      speech.stop()

      assert.equals(1, #vim_mock.jobstops)
      assert.is_false(speech.is_speaking())

      -- The killed job's exit must neither report an error nor start "second".
      local count = #vim_mock.jobstarts
      first.opts.on_exit(0, 143)
      assert.equals(count, #vim_mock.jobstarts)
      assert.equals(0, #vim_mock.notifications)
    end)

    it("holds new speech until spd-say --stop has finished", function()
      speech.speak("first")
      local first = vim_mock.jobstarts[1]
      speech.stop()
      local stop_job = vim_mock.last_jobstart_opts
      speech.speak("again")
      -- Started now, "again" could reach the daemon before --stop does.
      assert.equals("--stop", vim_mock.last_jobstart[2])
      assert.is_true(speech.is_speaking())

      stop_job.on_exit(0, 0)
      local last = vim_mock.last_jobstart
      assert.equals("again", last[#last])

      -- The old job exiting late must not disturb the new one.
      first.opts.on_exit(0, 0)
      assert.is_true(speech.is_speaking())
    end)

    it("does not block speech if spd-say --stop cannot start", function()
      vim_mock.jobstart_return = -1
      speech.stop()
      vim_mock.jobstart_return = nil
      speech.speak("hello")
      local last = vim_mock.last_jobstart
      assert.equals("hello", last[#last])
    end)
  end)
end)
