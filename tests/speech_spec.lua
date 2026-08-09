local vim_mock = require("helpers.vim_mock")
vim_mock.install()

local config = require("speak.config")
local speech = require("speak.speech")

describe("speech", function()
  before_each(function()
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
      assert.truthy(vim.tbl_contains(vim_mock.last_jobstart, "--voice-type=MALE1"))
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

  describe("stop", function()
    it("calls spd-say --stop", function()
      speech.stop()
      local cmd = vim_mock.last_jobstart
      assert.is_not_nil(cmd)
      assert.equals("spd-say", cmd[1])
      assert.equals("--stop", cmd[2])
    end)
  end)
end)
