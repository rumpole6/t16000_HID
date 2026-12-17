var main = func(addon) {
    
    # 1. Grab the native path handed down by FlightGear
    var my_dir = addon.basePath;
    
    # 2. Force the required trailing slash for directory scanning
    if (substr(my_dir, -1) != "/") {
        my_dir = my_dir ~ "/";
    }
    
    print("--------------------------------------------------");
    print("SYSTEM LOG: Automated Drop-In Scanner Active!");
    print("Scanning folder: " ~ my_dir);
    
    var folder_contents = directory(my_dir);
    
    if (folder_contents == nil) {
        print("SYSTEM LOG ERROR: Directory reading blocked by security sandbox.");
        print("--------------------------------------------------");
        return;
    }
    
    foreach (var filename; folder_contents) {
        # 3. Scan for any drop-in file ending in '.nas'
        # Ignore addon-main.nas itself so it doesn't loop forever
        if (substr(filename, -4) == ".nas" and filename != "addon-main.nas") {
            
            # Wrap the load execution in a closure to preserve the correct filename context
           (func(f) {
               setlistener("/sim/signals/fdm-initialized", func {
                   var target_file_path = my_dir ~ f;
                   print("SYSTEM LOG: BOOTING DROP-IN FILE -> " ~ f);
                   # 4. Compile and execute safely after subsystems are built
                   io.load_nasal(target_file_path, "my_bootup_module");
                });
            })(filename);
        }    
    }



    print("SYSTEM LOG: All drop-in scripts compiled successfully.");
    print("--------------------------------------------------");
}
