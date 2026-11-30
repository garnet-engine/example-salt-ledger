# Packages a built executable as "The Salt Ledger.app". `garnet bundle` does
# the work from garnet.project.json: Info.plist, icon, assets, native
# libraries and license notices for every shard in the dependency graph.
abort "usage: ruby bundle.rb EXECUTABLE OUTPUT.app" unless ARGV.size == 2
garnet = File.expand_path("../scripts/garnet", __dir__)
exec garnet, "bundle", "--project", __dir__, "--executable", ARGV[0], "-o", ARGV[1]
