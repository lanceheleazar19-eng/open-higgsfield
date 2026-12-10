use mlua::prelude::*;
use std::fs;
// Intérprete Luau mínimo para las pruebas de LOST PAIR (Luau real compilado por mlua).
// Uso: lrun check <ficheros...>  -> compila cada fichero y muestra errores de sintaxis
//      lrun run <fichero>         -> ejecuta el fichero con readfile/writefile/loadstring
fn main() -> LuaResult<()> {
    let args: Vec<String> = std::env::args().collect();
    let lua = Lua::new();
    let mode = args[1].as_str();
    let mut failed = false;
    if mode == "check" {
        for f in &args[2..] {
            let src = fs::read_to_string(f).expect("read");
            match lua.load(&src).set_name(f.as_str()).into_function() {
                Ok(_) => println!("ok   {}", f),
                Err(e) => { println!("FAIL {}\n{}", f, e); failed = true; }
            }
        }
    } else {
        let f = &args[2];
        let src = fs::read_to_string(f).expect("read");
        let print = lua.create_function(|_, s: String| { println!("{}", s); Ok(()) })?;
        lua.globals().set("hostprint", print)?;
        let readfile = lua.create_function(|_, p: String| Ok(fs::read_to_string(p).ok()))?;
        lua.globals().set("readfile", readfile)?;
        let writefile = lua.create_function(|_, (p, data): (String, String)| Ok(fs::write(p, data).is_ok()))?;
        lua.globals().set("writefile", writefile)?;
        let compile = lua.create_function(|l, (src, name): (String, String)| l.load(&src).set_name(name).into_function())?;
        lua.globals().set("loadstring", compile)?;
        if let Err(e) = lua.load(&src).set_name(f.as_str()).exec() { println!("ERROR {}", e); failed = true; }
    }
    if failed { std::process::exit(1) }
    Ok(())
}
