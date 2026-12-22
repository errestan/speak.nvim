local vim_mock = require("helpers.vim_mock")
vim_mock.install()

local config = require("speak.config")

describe("config", function()
  before_each(function()
    vim_mock.reset()
    config.setup({})
  end)

  describe("defaults", function()
    it("sets keymap to 'gs'", function()
      assert.equals("gs", config.options.keymap)
    end)

    it("leaves every speech option as nil", function()
      assert.is_nil(config.options.rate)
      assert.is_nil(config.options.pitch)
      assert.is_nil(config.options.volume)
      assert.is_nil(config.options.language)
      assert.is_nil(config.options.output_module)
      assert.is_nil(config.options.voice)
      assert.is_nil(config.options.synthesis_voice)
      assert.is_nil(config.options.punctuation)
    end)
  end)

  describe("unknown options", function()
    it("warns about and drops an unknown key", function()
      config.setup({ speed = 20, rate = 10 })
      assert.is_nil(config.options.speed)
      assert.equals(10, config.options.rate)
      assert.equals(1, #vim_mock.notifications)
      assert.equals(vim.log.levels.WARN, vim_mock.notifications[1].level)
      assert.truthy(vim_mock.notifications[1].msg:match("speed"))
    end)

    it("does not warn about any documented option", function()
      config.setup({
        keymap = "gs",
        rate = 1,
        pitch = 1,
        volume = 1,
        language = "en",
        output_module = "espeak-ng",
        voice = "male1",
        synthesis_voice = "English (Great Britain)",
        punctuation = "some",
      })
      assert.equals(0, #vim_mock.notifications)
    end)
  end)

  describe("keymap", function()
    it("accepts a custom keymap", function()
      config.setup({ keymap = "<leader>s" })
      assert.equals("<leader>s", config.options.keymap)
    end)
  end)

  describe("keymap validation", function()
    it("accepts false to disable keymaps", function()
      config.setup({ keymap = false })
      assert.equals(false, config.options.keymap)
    end)

    it("rejects a non-string, non-false keymap and keeps the default", function()
      config.setup({ keymap = 123 })
      assert.equals("gs", config.options.keymap)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("opts table", function()
    it("does not mutate the caller's table on validation failure", function()
      local opts = { rate = 999 }
      config.setup(opts)
      assert.equals(999, opts.rate)
    end)
  end)

  describe("rate validation", function()
    it("accepts valid rate values", function()
      config.setup({ rate = 0 })
      assert.equals(0, config.options.rate)

      config.setup({ rate = -100 })
      assert.equals(-100, config.options.rate)

      config.setup({ rate = 100 })
      assert.equals(100, config.options.rate)
    end)

    it("rejects rate below -100", function()
      config.setup({ rate = -101 })
      assert.is_nil(config.options.rate)
      assert.equals(1, #vim_mock.notifications)
    end)

    it("rejects rate above 100", function()
      config.setup({ rate = 101 })
      assert.is_nil(config.options.rate)
      assert.equals(1, #vim_mock.notifications)
    end)

    it("rejects a fractional rate", function()
      config.setup({ rate = 20.5 })
      assert.is_nil(config.options.rate)
      assert.equals(1, #vim_mock.notifications)
    end)

    it("rejects non-numeric rate", function()
      config.setup({ rate = "fast" })
      assert.is_nil(config.options.rate)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("pitch validation", function()
    it("accepts valid pitch values", function()
      config.setup({ pitch = 50 })
      assert.equals(50, config.options.pitch)
    end)

    it("rejects out-of-range pitch", function()
      config.setup({ pitch = 200 })
      assert.is_nil(config.options.pitch)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("volume validation", function()
    it("accepts valid volume values", function()
      config.setup({ volume = -50 })
      assert.equals(-50, config.options.volume)
    end)

    it("rejects out-of-range volume", function()
      config.setup({ volume = -200 })
      assert.is_nil(config.options.volume)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("string options", function()
    it("accepts language", function()
      config.setup({ language = "fr" })
      assert.equals("fr", config.options.language)
    end)

    it("accepts output_module", function()
      config.setup({ output_module = "espeak-ng" })
      assert.equals("espeak-ng", config.options.output_module)
    end)

    it("accepts voice", function()
      config.setup({ voice = "female1" })
      assert.equals("female1", config.options.voice)
    end)

    it("lower-cases voice, since spd-say rejects upper case", function()
      config.setup({ voice = "CHILD_FEMALE" })
      assert.equals("child_female", config.options.voice)
    end)

    it("rejects an unknown voice", function()
      config.setup({ voice = "robot" })
      assert.is_nil(config.options.voice)
      assert.equals(1, #vim_mock.notifications)
    end)

    it("rejects a non-string voice", function()
      config.setup({ voice = 1 })
      assert.is_nil(config.options.voice)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("string option validation", function()
    for _, name in ipairs({ "language", "output_module", "synthesis_voice" }) do
      it("rejects a non-string " .. name, function()
        config.setup({ [name] = 42 })
        assert.is_nil(config.options[name])
        assert.equals(1, #vim_mock.notifications)
      end)

      it("rejects an empty " .. name, function()
        config.setup({ [name] = "" })
        assert.is_nil(config.options[name])
        assert.equals(1, #vim_mock.notifications)
      end)
    end

    it("accepts synthesis_voice", function()
      config.setup({ synthesis_voice = "English (Great Britain)" })
      assert.equals("English (Great Britain)", config.options.synthesis_voice)
    end)
  end)

  describe("punctuation", function()
    it("accepts each mode, lower-casing it", function()
      for _, mode in ipairs({ "none", "SOME", "Most", "all" }) do
        config.setup({ punctuation = mode })
        assert.equals(mode:lower(), config.options.punctuation)
      end
      assert.equals(0, #vim_mock.notifications)
    end)

    it("rejects an unknown mode", function()
      config.setup({ punctuation = "loud" })
      assert.is_nil(config.options.punctuation)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)

  describe("multiple options", function()
    it("merges all valid options together", function()
      config.setup({ rate = 20, pitch = -10, volume = 50, language = "en" })
      assert.equals(20, config.options.rate)
      assert.equals(-10, config.options.pitch)
      assert.equals(50, config.options.volume)
      assert.equals("en", config.options.language)
    end)

    it("rejects invalid options while accepting valid ones", function()
      config.setup({ rate = 999, pitch = 10 })
      assert.is_nil(config.options.rate)
      assert.equals(10, config.options.pitch)
      assert.equals(1, #vim_mock.notifications)
    end)
  end)
end)
