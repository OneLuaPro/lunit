-- Pandoc filter for lunit.html. It compares README.md with lua/lunit.lua. A
-- dead link, a function or option that is not described, and the description
-- of one that does not exist are errors and stop the build.
--
-- Metadata: source = lua/lunit.lua

local stringify = pandoc.utils.stringify

local function readFile (name)
   local file = assert(io.open(name, "r"))
   local text = file:read("a")
   file:close()
   return text
end

-- The names in the first column of all tables, except those of the events in
-- the chapter "Runners": "lunit.run()" and "assert()" become "run" and
-- "assert", an option keeps its hyphens.
local function namesInTables (doc)
   local functions, options = {}, {}
   local function collect (code)
      local text = code.text
      local option = text:match("^%-%-?%a*")
      if option then
         options[option] = true
      else
         local name = text:match("^lunit%.([%w_]+)") or text:match("^([%w_]+)%(")
         if name then functions[name] = true end
      end
   end
   local isRunner = false
   for _, block in ipairs(doc.blocks) do
      if block.t == "Header" and block.level <= 2 then
         isRunner = block.identifier == "runners"
      elseif block.t == "Table" and not isRunner then
         for _, body in ipairs(block.bodies) do
            for _, row in ipairs(body.body) do
               pandoc.walk_block(pandoc.Div(row.cells[1].contents),
                                 { Code = collect })
            end
         end
      end
   end
   return functions, options
end

local function compare (what, documented, existing)
   local wrong = pandoc.List()
   for name in pairs(existing) do
      if not documented[name] then wrong:insert(name) end
   end
   for name in pairs(documented) do
      if not existing[name] then
         wrong:insert(name .. " (only in the documentation)")
      end
   end
   if #wrong > 0 then
      wrong:sort()
      error("lunit docs: " .. what .. " not documented: "
            .. table.concat(wrong, ", "))
   end
end

local function checkLinks (doc)
   local ids = {}
   doc:walk({
      Header = function (header)
         assert(not ids[header.identifier],
                "lunit docs: two headings with the id " .. header.identifier)
         ids[header.identifier] = true
      end
   })
   doc:walk({
      Link = function (link)
         local id = link.target:match("^#(.+)$")
         assert(not id or ids[id],
                "lunit docs: no heading for the link #" .. tostring(id))
      end
   })
end

function Pandoc (doc)
   local source = readFile(stringify(doc.meta.source))
   local functions, options = namesInTables(doc)

   -- lunit is pure Lua, so its functions can be read from the module itself
   local existing = {}
   for name in pairs(assert(load(source, "@lunit.lua"))()) do
      existing[name] = true
   end
   compare("functions", functions, existing)

   existing = {}
   for option in source:gmatch('arg == "(%-[%a%-]*)"') do
      existing[option] = true
   end
   assert(next(existing), "lunit docs: no options in lunit.lua")
   compare("options", options, existing)

   checkLinks(doc)
   doc.meta.source = nil
   return doc
end
