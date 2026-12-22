#@ File (label = "Input directory", style = "directory") input
#@ File (label = "Output directory", style = "directory") output
#@ String (label = "File suffix", value = ".TIF") suffix

// Define an array of identifiers to look for in the filenames
identifiers = newArray("A01", "A02", "A03"); // Add more identifiers as needed

for (id = 0; id < identifiers.length; id++) {
    processFolder(input, identifiers[id]);
}



function processFolder(input, identifier) {
    list = getFileList(input);
	list_tiff = newArray(0);
	
	
    // Filter TIFF files
    for (i = 0; i < list.length; i++) {
        if (endsWith(list[i], ".TIF")) {
            list_tiff = Array.concat(list_tiff, list[i]);
        }
    }

    // Iterate through identifiers
    for (a = 0; a < identifiers.length; a++) {
        list_well = newArray(0);
        // Check if any of the TIFF files contain the identifier
        for (i = 0; i < list_tiff.length; i++) {
            if (indexOf(list_tiff[i], identifiers[a]) != -1) {
                list_well = Array.concat(list_well, list_tiff[i]);
            }
        }
        print("Identifier: " + identifiers[a]);
        Array.print(list_well);
        
        for (x = 0; x < list_well.length; x++){
        	open(input + File.separator + list_well[x]);
 
        }
        run("Images to Stack", "use");
        
        setSlice(1);
        slice_name = getInfo("slice.label");
        print(slice_name);
        slice_name = substring(slice_name, 0,lengthOf(slice_name)-5);
        print(slice_name);
        filePath = input + File.separator + "TileConfiguration2.txt";
        filePath2 = input + File.separator + "TileConfiguration2.registered.txt";
        File.delete(filePath);
        
        // Use File.saveString or File.append to write to the file
        File.append("dim=2\n\n", filePath);

        File.append(slice_name + "f00d2.TIF; ; (0.0,0.0)\n", filePath);
        File.append(slice_name + "f01d2.TIF; ; (0.0,-1508.96659442)\n", filePath);
        File.append(slice_name + "f02d2.TIF; ; (0.0,-3017.93318885)\n", filePath);
        File.append(slice_name + "f03d2.TIF; ; (-2021.11900953,-3017.93318885)\n", filePath);
        File.append(slice_name + "f04d2.TIF; ; (-2021.11900953,-1508.96659442)\n", filePath);
        File.append(slice_name + "f05d2.TIF; ; (-2021.11900953,0.0)\n", filePath);
        File.append(slice_name + "f06d2.TIF; ; (-2021.11900953,1508.96659442)\n", filePath);
        File.append(slice_name + "f07d2.TIF; ; (0.0,1508.96659442)\n", filePath);
        File.append(slice_name + "f08d2.TIF; ; (2020.96010403,1508.96659442)\n", filePath);
        File.append(slice_name + "f09d2.TIF; ; (2020.96010403,0.0)\n", filePath);
        File.append(slice_name + "f10d2.TIF; ; (2020.96010403,-1508.96659442)\n", filePath);
        File.append(slice_name + "f11d2.TIF; ; (2020.96010403,-3017.93318885)\n", filePath);
        File.append(slice_name + "f12d2.TIF; ; (2020.96010403,-4526.89978327)\n", filePath);
        File.append(slice_name + "f13d2.TIF; ; (0.0,-4526.89978327)\n", filePath);
        File.append(slice_name + "f14d2.TIF; ; (-2021.11900953,-4526.89978327)\n", filePath);

        run("Grid/Collection stitching", "type=[Positions from file] order=[Defined by TileConfiguration] directory=[" + input + "] layout_file=TileConfiguration2.txt fusion_method=[Linear Blending] regression_threshold=0.30 max/avg_displacement_threshold=2.50 absolute_displacement_threshold=3.50 computation_parameters=[Save memory (but be slower)] image_output=[Fuse and display]");
        run("Subtract Background...", "rolling=50 sliding");

		run("Set Measurements...", "area mean standard min center perimeter fit shape feret's integrated median skewness area_fraction display redirect=None decimal=2");
		rename(slice_name);


		waitForUser("Select ROIs", "Select Area");
		roiManager("Add");
		roiManager("Measure");
		roiManager("reset");
		
		close("*");

        
    }
}
