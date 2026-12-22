#@ File (label = "Input directory", style = "directory") input
#@ File (label = "Output directory", style = "directory") output
#@ String (label = "File suffix", value = ".TIF") suffix
#@ String(label = "File prefix", value = "scan_Plate_R_p00_0_") prefix

//-----------------------------------------SETTINGS-----------------------------------------
//------------------------------------------------------------------------------------------

// Define (max) identifiers to look for in the filenames
identifiers = newArray("A01", "A02", "A03"); // Add more identifiers as needed

// Define (max) channels to look for in the filenames
channels = newArray("d0","d1","d2","d3"); // Add more channels as needed

//------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------

print("\\Clear");
print("START");
print("\n Selected wells:")
Array.print(identifiers);
print("------------------------")
print("Selected channels:")
Array.print(channels);
print("------------------------")

//Stitch images
for (id = 0; id < identifiers.length; id++) {
    for (ch = 0; ch < channels.length; ch++){
    	processScanFolder(input, output, identifiers[id], channels[ch]);
    }
}

//Measure stitched images
measure(input, output, channels, identifiers);
print("\n END");

//------------------------------------------------------------------------------------------


function measure(input, output,channels, identifiers){
	
//-----------------------------------------SETTINGS-----------------------------------------
//------------------------------------------------------------------------------------------
	//names for [d0,d1,d2,d3]
	channelnames = newArray("GFP","DAPI","RFP","FARRED");
//------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------
	
	close("*");
	roiManager("Reset");
	run("Clear Results");
	
	run("Set Measurements...", "area mean integrated display redirect=None decimal=3");
	
	// Create ROI folder
	output_ROI = output + File.separator + "ROI";
	File.makeDirectory(output_ROI);
	
	// Create the Custom results table
	if (!isOpen("Custom Table")) {
		// Create a new table with the specified title
		Table.create("Custom Table");
	}
	print("Process stitched Files");
	processStitchedFiles(output, channelnames);
	
 	//Save results
	selectWindow("Custom Table");
	saveAs("Custom Table", output + File.separator + "Custom_table.txt");
}

function processStitchedFiles(input, channelnames) {
	print("Process stitched Files in: " + input);
	fileList = newArray(0);
	list = getFileList(input);
	
	for (i = 0; i < list.length; i++) {
		if(endsWith(list[i], ".tif")) {
			dotIndex = lastIndexOf(list[i], ".");
			well = substring(list[i], 0, dotIndex -2);
			fileList = Array.concat(fileList,well);
		}
	}
	
	fileList = Array.sort(fileList);
	
	uniqueList = newArray(0);
	temp="";
	for (i = 0; i < fileList.length; i++) {
		if(i != 0 && fileList[i] == temp){
			continue;
		} else {
			temp = fileList[i];
			uniqueList = Array.concat(uniqueList,temp);
		}
	}
	
	print("Wells:");
	Array.print(uniqueList);
		
	for(i=0; i< uniqueList.length; i++){
		print(uniqueList[i]);
		processFile(input, output, uniqueList[i], channelnames);
	}
}


 
function processFile(input, output, file, channelnames) {
	var channelList = newArray(0);
	
	// Open the d2 file first:
	if(File.exists(input + File.separator + file + "d2" + suffix)){
		open(input + File.separator + file + "d2" + suffix);
		print("Open file " + input + File.separator + file + "d2" + suffix);
		channelList = Array.concat(channelList,2);
	}
	
	// Open other files if available:
	if(File.exists(input + File.separator + file + "d0" + suffix)){
		open(input + File.separator + file + "d0" + suffix);
		print("Open file " + input + File.separator + file + "d0" + suffix);
		channelList = Array.concat(channelList,0);
	}
	if(File.exists(input + File.separator + file + "d1" + suffix)){
		open(input + File.separator + file + "d1" + suffix);
		print("Open file " + input + File.separator + file + "d1" + suffix);
		channelList = Array.concat(channelList,1);
	}
	if(File.exists(input + File.separator + file + "d3" + suffix)){
		open(input + File.separator + file + "d3" + suffix);
		print("Open file " + input + File.separator + file + "d3" + suffix);
		channelList = Array.concat(channelList,3);
	}
		
	run("Set Scale...", "distance=16272.07 known=25400 unit=um global");
	run("Images to Stack", "use");
	run("Stack to Hyperstack...", "order=xyczt(default) channels=" + channelList.length + " slices=1 frames=1 display=Color");
	
	// Set Channels to gray
	for (i = channelList.length ; i > 0; i--) {
		Stack.setChannel(i);
		run("Grays");
	}
	
	waitForUser("Select ROIs", "Select Area");
	while(Roi.size == 0){
		Dialog.create("No area selected");
		Dialog.addMessage("Please select an Area", 12, "#ff0000");
  		Dialog.addMessage("Try it again?");
  		Dialog.show;
  		Roi.remove;
  		waitForUser("Select ROIs", "Select Area");
	}
	
	Stack.setChannel(1);
	roiManager("Add");
	
	currentSize = Table.size("Custom Table");
	// Insert label and object data into the table
	Table.set("Label", currentSize, file);
	Table.set("Object", currentSize, currentSize + 1);

	// Measure channels
	for (i = 1; i <= channelList.length; i++) {
		print("meassureChannel " + channelnames[channelList[i-1]]);
		measureChannel(i, channelnames[channelList[i-1]], currentSize);
	}
	
	roiManager("Save", output_ROI + File.separator + ".roi");
	close("*");
	roiManager("Reset");

	print("Saving to: " + output);
}


// Define a function to measure and store results for a specific channel
function measureChannel(channel, prefix, currentSize) {
    Stack.setChannel(channel);  // Set the correct channel
    wait(500);
    Roi.setPosition(1);  // Ensure the ROI is at position 1
    roiManager("Measure");  // Measure the ROI
    updateResults();  // Update the results table

	selectWindow("Custom Table");
    // Insert measurements into the table
    AreaValue = getResult("Area", 0);
    Table.set(prefix + "_AREA (in µm2)", currentSize, AreaValue);
    MeanValue = getResult("Mean", 0);
    Table.set(prefix + "_MEAN", currentSize, MeanValue);
    IntDen = getResult("RawIntDen", 0);
    Table.set(prefix + "_RawIntDen", currentSize, IntDen);
    Table.update;	
    
    run("Clear Outside", "stack");
    // Calculate percentage of oversaturated pixels (above 4095)
    
    setThreshold(4095, 4095);  // Set threshold to detect oversaturated pixels
    run("Clear Results");
    // Limit to threshold
    run("Set Measurements...", "area mean integrated limit display redirect=None decimal=3");
 	Roi.setPosition(1);
    run("Measure");  // Measure the oversaturated area
    updateResults();  // Update the results table
    OversaturatedArea = getResult("Area", 0);  // Get the area of oversaturated pixels
    
    // Return to normal
    run("Set Measurements...", "area mean integrated display redirect=None decimal=3");
     
    // Calculate the percentage of oversaturated pixels
    selectWindow("Custom Table");
    OversaturatedPercentage = (OversaturatedArea / AreaValue) * 100;
    Table.set(prefix + "_Oversaturated %", currentSize, OversaturatedPercentage);
    Table.update;	
    	
    resetThreshold; // Reset the threshold
    run("Clear Results");
}



function processScanFolder(input, output, identifier, channel) {
    list = getFileList(input);
	
	list_tiff = newArray(0);
    // Filter files with specified prefix channel and suffix
    for (i = 0; i < list.length; i++) {
        if ((!File.isDirectory(input + File.separator + list[i])) && endsWith(list[i], channel+suffix) && startsWith(list[i], prefix)) {
            list_tiff = Array.concat(list_tiff, list[i]);
        }
    }

    list_well = newArray(0);
    // Check if any of the TIFF files contain the identifier and channel
    for (i = 0; i < list_tiff.length; i++) {
        if (indexOf(list_tiff[i], identifier) != -1) {
            list_well = Array.concat(list_well, list_tiff[i]);
        }
    }
    
    count = list_well.length;
    if(count != 15){
    	print("\n----------------------------");
    	print("Warning: the number of images for well " + identifier + " and channel " + channel + " is not equal to 15");
    	print("--> skip channel " + channel + " for well " + identifier);
    	print("----------------------------\n");
    } else {
    	print("---" + count + " Pictures for well " + identifier + " and channel " + channel + " ---");
    	
	    
	    filePath = input + File.separator + "TileConfiguration2.txt";
	    filePath2 = input + File.separator + "TileConfiguration2.registered.txt";
	    File.delete(filePath);
	    
	    temp = "" + channel + suffix;
	    slice_name = "" + prefix + identifier; 
	    
	    File.append("dim=2\n\n", filePath);
	    File.append(slice_name + "f00" + temp +"; ; (0.0,0.0)\n", filePath);
	    File.append(slice_name + "f01" + temp +"; ; (0.0,-1508.96659442)\n", filePath);
	    File.append(slice_name + "f02" + temp +"; ; (0.0,-3017.93318885)\n", filePath);
	    File.append(slice_name + "f03" + temp +"; ; (-2021.11900953,-3017.93318885)\n", filePath);
	    File.append(slice_name + "f04" + temp +"; ; (-2021.11900953,-1508.96659442)\n", filePath);
	    File.append(slice_name + "f05" + temp +"; ; (-2021.11900953,0.0)\n", filePath);
	    File.append(slice_name + "f06" + temp +"; ; (-2021.11900953,1508.96659442)\n", filePath);
	    File.append(slice_name + "f07" + temp +"; ; (0.0,1508.96659442)\n", filePath);
	    File.append(slice_name + "f08" + temp +"; ; (2020.96010403,1508.96659442)\n", filePath);
	    File.append(slice_name + "f09" + temp +"; ; (2020.96010403,0.0)\n", filePath);
	    File.append(slice_name + "f10" + temp +"; ; (2020.96010403,-1508.96659442)\n", filePath);
	    File.append(slice_name + "f11" + temp +"; ; (2020.96010403,-3017.93318885)\n", filePath);
	    File.append(slice_name + "f12" + temp +"; ; (2020.96010403,-4526.89978327)\n", filePath);
	    File.append(slice_name + "f13" + temp +"; ; (0.0,-4526.89978327)\n", filePath);
	    File.append(slice_name + "f14" + temp +"; ; (-2021.11900953,-4526.89978327)\n", filePath);
	
	    run("Grid/Collection stitching", "type=[Positions from file] order=[Defined by TileConfiguration] directory=[" + input + "] layout_file=TileConfiguration2.txt fusion_method=[Linear Blending] regression_threshold=0.30 max/avg_displacement_threshold=2.50 absolute_displacement_threshold=3.50 computation_parameters=[Save memory (but be slower)] image_output=[Fuse and display]");
	    print("Subtract background");
	    run("Subtract Background...", "rolling=50 sliding");
		print("Set measurements");
		run("Set Measurements...", "area mean standard min center perimeter fit shape feret's integrated median skewness area_fraction display redirect=None decimal=2");
		name = "well " + identifier + "_channel " + channel;
		file = "" + output + File.separator + identifier + channel + ".TIF";
		rename(name);
		File.delete(file);
		setSlice(1);
		Stack.setChannel(1);
		run("Duplicate...","Channels (c)=[1]");
		saveAs("TIFF[Ja]", file);
		print("saved under " + file);
    	print("--- End for well " + identifier + " and channel " + channel + " ---");
    }
	close("*");        
}
