//	JPN tools

// -----------------------------CONFIGURATION-----------------------------------------------------

// Provide the labels of all channels in the raw ome.tiff files. Labels that denote channels
// that should note be included in the Image5D generation should end with *
var CHANNEL_LABELS = "1=Argon* 2=CD45 3=Xenon131* 4=Xenon134* 5=alphaSMA 6=MHCII 7=Vimentin 8=PECAM 9=F480 10=CD68 11=EpCAM 12=CD44 13=Ly6G 14=CD3e 15=PDL1 16=CD103 17=FoxP3 18=TCRgd 19=PVR 20=CD86 21=PD1 22=NKP46 23=CD8a 24=CD206 25=pS6 26=CD4 27=Casp3 28=Ki67 29=B220 30=DNA1 31=DNA2 32=CD11c"

// Provide the labels of all the channels in the generated Image5D (i.e. without removed channels)
var CHANNEL_LABELS_NO_EMPTY = "1=CD45 2=alphaSMA 3=MHCII 4=Vimentin 5=PECAM 6=F480 7=CD68 8=EpCAM 9=CD44 10=Ly6G 11=CD3e 12=PDL1 13=CD103 14=FoxP3 15=TCRgd 16=PVR 17=CD86 18=PD1 19=NKP46 20=CD8a 21=CD206 22=pS6 23=CD4 24=Casp3 25=Ki67 26=B220 27=DNA1 28=DNA2 29=CD11c"

// -----------------------------MACRO_CODE--------------------------------------------------------

// Open the image with renamed channel names in one click:
macro "Open Image5D Action Tool - Cf33T2f165C33fTbb11D" {
	path = File.openDialog("Select an Image5D file");
	run("Open Image5D", "open=[" + path + "]");
	run("Set Channel Labels", CHANNEL_LABELS_NO_EMPTY);
}
 
// Convert an ome.tiff file to an Image5D file. Some processing is performed
// automatically on every image.
macro "Convert to Image5D Action Tool - L0050L0f5fL000fL5053L5f5dL37d7Ld7b9Ld7b5C33fL90f0L9fffLf0ffL9093L9f9d" {
	// Set the input and output directories
	input = getDirectory("Select input directory with ome.tiff files");
	output = getDirectory("Select output directory");

	// Get the list of ome.tiff files
	ometiffs = getFileList(input);
	
	// Get a list of all the channel names
	channelLabels = split(CHANNEL_LABELS);
	
	// Make sure to SPLIT CHANNELS while importing each file
	for (i=0; i<ometiffs.length; i++) {
		// Check if the current file is an ome.tiff file
		if (!endsWith(ometiffs[i], "ome.tiff")){
			continue;
		}
		
		run("Bio-Formats Importer", "open=[" + input + ometiffs[i] +
			"] color_mode=Default rois_import=[ROI manager] split_channels " + 
			"view=Hyperstack stack_order=XYCZT use_virtual_stack");
		
		// Close all the channels that have a * in their name
		for (c=0; c<channelLabels.length; c++) {
			if (matches(channelLabels[c], "[0-9]=[A-Za-z0-9]*[*]")) {
				selectWindow(ometiffs[i] + " - C=" +
							 parseInt(substring(channelLabels[c], 0, 1)) - 1);
				close();
			} else if (matches(channelLabels[c], "[0-9][0-9]=[A-Za-z0-9]*[*]")) {
				selectWindow(ometiffs[i] + " - C=" +
							 parseInt(substring(channelLabels[c], 0, 2)) - 1);
				close();
			}
		}
		
		list = getList("image.titles");
		
		// For each image, enhance contrast (auto) and convert to 16-bit
		for (n=0; n<list.length; n++) {
			selectWindow(list[n]);
			run("Remove Outliers...", "radius=2 threshold=50 which=Bright");
			run("Median...", "radius=0.5");
			run("Enhance Contrast", "saturated=0.35");
			run("16-bit");
		}
		
		// TODO: add parameter to set the scale?
		
		// Convert the images to an Image5D and set the proper scale
		nchannels = nImages();
		run("Images to Stack", "name=" + ometiffs[i] + " title=[] use");
		run("Stack to Image5D", "3rd=ch 4th=z 3rd_dimension_size=" +
			list.length + " 4th_dimension_size=1 assign");

		Stack.setXUnit("um");
		Stack.setYUnit("um");
		run("Properties...", "channels=" + nchannels + " slices=1 frames=1 pixel_width=1.0000" +
			" pixel_height=1.0000 voxel_depth=1.0000");
		
		// Rename & save
		name = replace(ometiffs[i], ".ome", "_I5D");
		run("Save Image5D", "save=" + output + name);
		close();
		
		print(ometiffs[i] + " succesfully converted to Image5D");
	}

	print("Script executed: " + i + " images created.");
}
 
// Convert generated overlays (white shapes on a black background) to selections
macro "Convert Overlay To selection Action Tool - Cf33R03ddC33fR40dd" {
	// Set-up and get a list of overlay files
	setOption("BlackBackground", true);
	input = getDirectory("Select directory with overlays");
	overlays = getFileList(input);
	
	// Hold the number of selections in the ROI manager in count:
	// this way we can add new selections without having to remove existing ones
	count = roiManager("count");
	
	for (i = 0; i<overlays.length; i++) {
		open(input + overlays[i]);
		run("Convert to Mask");
		run("Create Selection");
		roiManager("Add");
		roiManager("Select", count + i);
		roiManager("Rename", overlays[i]);
		close();
	}
}

// Convert an Image5D to 
macro "Convert To RGB Action Tool - Cf33T0c08RC3b3T6c08GC33fTcc08B" {
	run("Image5D Stack to RGB");
}
  
macro "Create A Figure Action Tool - L00f0L000fLfff0Lff0fC33fT4807XC000F6c82" {
	// Enable expandable arrays:
	setOption("ExpandableArrays", true);
	
	// Check if the scaling has been set:
	Stack.getUnits(X, Y, Z, Time, Value);
	if (X == "pixel"){
		Stack.setXUnit("um");
		Stack.setYUnit("um");
		run("Properties...", "channels=1 slices=1 frames=1 pixel_width=1.0000" +
			" pixel_height=1.0000 voxel_depth=1.0000");
		//exit("Please set the scaling with Image > Properties");		
	}
	
	// Include the current selection in the figure
	run("Flatten");
	
	// Get a list of non-empty rows of the result table
	trueResults = newArray();
	i = 0;
	maxStrLen = 0;
	
	for (n = 0; n < nResults; n++) {
		if (getResultString("label", n) != 0) {
			trueResults[i] = n;
			if (lengthOf(getResultString("label", n)) > maxStrLen) {
				maxStrLen = lengthOf(getResultString("label", n));
			}
			i++;
		}
	}
	
	// Constants for plotting the annotation / scale bar boxes
	OFFSET = 7;
	SCALEBARW = 100;
	SCALEBARH = 25;
	PADDING = 10;
	
	if (getWidth() > 2500 || getHeight() > 2500) {
		CHARWIDTH = 50;
		PADDINGBOT = CHARWIDTH - 7;
		SCALEBARW = 250;
	} else if (getWidth() > 900 || getHeight() > 900) {
		CHARWIDTH = 30;
		PADDINGBOT = CHARWIDTH - 7;
	} else {
		CHARWIDTH = 20;
		PADDINGBOT = 0;
	}
	
	SPACINGY = CHARWIDTH * 1.2;
	SPACINGX = CHARWIDTH / 2;
	
	
	
	
	// draw a black box around the annotations
	makeRectangle(OFFSET,
				  OFFSET,
				  0.7*maxStrLen*CHARWIDTH + 1.7*CHARWIDTH,
				  OFFSET + SPACINGX + SPACINGY*trueResults.length);
				  
	run("Subtract...", "value=100");	
	makeRectangle(0,0,0,0);
	setColor("white");
	drawRect(OFFSET,
			 OFFSET,
			 0.7*maxStrLen*CHARWIDTH + 1.7*CHARWIDTH,
			 OFFSET + SPACINGX + SPACINGY*trueResults.length);
	
	
	setFont("Arial Black", CHARWIDTH, "bold antialiased");
	y = OFFSET + SPACINGY*1.3;
	
	for (i = 0; i < trueResults.length; i++) {
		res = trueResults[i];
		red = getResult("red", res);
		green = getResult("green", res);
		blue = getResult("blue", res);		
		setColor(red, green, blue);
		drawString(getResultString("label", res), OFFSET + SPACINGX, y);
		y += SPACINGY;
	}
	


	
	// Remove intensity to create a box for the scale bar
	makeRectangle(getWidth()-SCALEBARW-OFFSET-PADDING*2,
				  getHeight()-SCALEBARH-OFFSET-PADDING*2,
				  SCALEBARW + PADDING*2,
				  SCALEBARH + PADDING*2);
	run("Subtract...", "value=100");
	makeRectangle(0,0,0,0);
	setColor("white");
	drawRect(getWidth()-SCALEBARW-OFFSET-PADDING*2,
				  getHeight()-SCALEBARH-OFFSET - PADDINGBOT -PADDING*2,
				  SCALEBARW + PADDING*2,
				  SCALEBARH + PADDINGBOT + PADDING*2);
	
	makeRectangle(getWidth() - SCALEBARW - OFFSET - PADDING,
				  getHeight() - OFFSET - PADDING - PADDINGBOT - SCALEBARH,
				  SCALEBARW,
				  SCALEBARH);
	run("Scale Bar...", "width=" + SCALEBARW + " height=8 thickness=" + CHARWIDTH/2 + " font=" + CHARWIDTH-7 + 
		" color=White background=None location=[At Selection] horizontal bold");
	makeRectangle(0,0,0,0);
}


macro "Get ROI Manager Action Tool - T0c10RT7c10OTfc10I" {
	run("ROI Manager...");
}


macro "Set Channel Labels Action Tool - L0020L4060L313eL0f2fL4f6fC33fT8d11A" {
	run("Set Channel Labels");
}


//	JPN tools
// crop icon L0020L0002Lf0f2Lf0d0LfffdLffdfL0f0dL0f2fL6090L0609Lf6f9L6f9f
// label icon L0020L4060L313eL0f2fL4f6fC33fT8d11A