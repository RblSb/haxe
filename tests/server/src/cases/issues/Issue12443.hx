package cases.issues;

class Issue12443 extends DisplayTestCase {
	/**
		class Main {
			static function main() {
				Test.{-1-}
			}
		}
	**/
	function test(_) {
		vfs.putContent("Test.hx", "
			class Test {
				public static function foo():Void {}
			}
		");
		vfs.putContent("Main.hx", "
			class Main {
				static function main() {
					Test.foo;
				}
			}
		");
		var args = ["-main", "Main", "--interp"];
		runHaxeJson(args, ServerMethods.Configure, {noModuleChecks: true});
		runHaxe(args);
		assertSuccess();

		vfs.putContent("Test.hx", "
			class Test {
				public static function foo2():Void {}
			}
		");
		var testFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/Test.hx"));
		runHaxeJson(args, ServerMethods.Invalidate, {file: testFullPath});

		vfs.putContent("Main.hx", source);
		var mainFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/Main.hx"));
		runHaxeJson(args, ServerMethods.Invalidate, {file: mainFullPath});

		var res = runHaxeJson(args, DisplayMethods.Completion, {file: mainFullPath, offset: offset(1), wasAutoTriggered: false});
		var names = [for (item in res.items) item.args.field.name];
		Assert.contains("foo2", names);
		Assert.notContains("foo", names);
	}

	/**
		class DisplayFile {
			public static var b:B;
			static function main() {
				B.f{-1-}oo();
			}
		}
	**/
	function testInitMacroLoadsDisplayFileWithInvalidatedDep(_) {
		vfs.putContent("B.hx", "
			class B {
				public static function foo():Void {}
			}
		");
		vfs.putContent("DisplayFile.hx", source);
		vfs.putContent("A.hx", "
			class A {
				public static var d:DisplayFile;
			}
		");
		vfs.putContent("Init.hx", "
			class Init {
				public static function init() {
					haxe.macro.Context.onAfterInitMacros(() -> haxe.macro.Context.getType('A'));
				}
			}
		");
		var args = ["-main", "DisplayFile", "--macro", "Init.init()", "--interp"];
		runHaxeJson(args, ServerMethods.Configure, {noModuleChecks: true});
		runHaxe(args);
		assertSuccess();

		vfs.putContent("B.hx", "
			class B {
				public static function foo():Int return 0;
			}
		");
		var bFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/B.hx"));
		runHaxeJson(args, ServerMethods.Invalidate, {file: bFullPath});

		var displayFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/DisplayFile.hx"));
		var res = runHaxeJson(args, DisplayMethods.Hover, {file: displayFullPath, offset: offset(1)});
		assertSuccess();
		Assert.equals("() -> Int", printer.printType(res.item.type));
	}

	/**
		class Main {
			static function main() {
				var x = Holder.e;
				MyEnum.{-1-}
			}
		}
	**/
	function testLazyBadBinaryModuleNotLeaked(_) {
		vfs.putContent("MyEnum.hx", "
			enum MyEnum {
				Old;
			}
		");
		vfs.putContent("Holder.hx", "
			class Holder {
				public static var e:MyEnum;
			}
		");
		vfs.putContent("Main.hx", "
			class Main {
				static function main() {
					var x = Holder.e;
					var y = MyEnum.Old;
				}
			}
		");
		var args = ["-main", "Main", "--interp"];
		runHaxeJson(args, ServerMethods.Configure, {noModuleChecks: true});
		runHaxe(args);
		assertSuccess();

		vfs.putContent("MyEnum.hx", "
			enum MyEnum {
				New;
			}
		");
		var enumFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/MyEnum.hx"));
		runHaxeJson(args, ServerMethods.Invalidate, {file: enumFullPath});

		vfs.putContent("Main.hx", source);
		var mainFullPath = new FsPath(sys.FileSystem.fullPath(testDir + "/Main.hx"));
		runHaxeJson(args, ServerMethods.Invalidate, {file: mainFullPath});

		var res = runHaxeJson(args, DisplayMethods.Completion, {file: mainFullPath, offset: offset(1), wasAutoTriggered: false});
		var names = [for (item in res.items) item.args.field.name];
		Assert.contains("New", names);
		Assert.notContains("Old", names);
	}
}
