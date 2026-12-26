# Reads HOGDescriptor::getDefaultPeopleDetector() of OpenCV 3.4.20 (modules/objdetect/src/hog.cpp) and writes its 3781 coefficients as a C header, token for token.
import re, sys
t = open(sys.argv[1] + '/modules/objdetect/src/hog.cpp').read()
a = t.index('std::vector<float> HOGDescriptor::getDefaultPeopleDetector()'); a = t.index('{', t.index('static const float detector[]', a)); b = t.index('};', a)
nums = re.findall(r'-?\d+\.\d+(?:[eE][-+]?\d+)?f', t[a:b]); assert len(nums) == 3781, len(nums)
assert re.sub(r'[\s,]', '', t[a + 1:b]) == ''.join(nums)
o = ['/* The coefficients of OpenCV\'s default people detector (OpenCV 3.4.20, modules/objdetect/src/hog.cpp, HOGDescriptor::getDefaultPeopleDetector): a linear classifier over the',
     '   3780 values of a 64 x 128 window (blocks of 16 x 16, steps and cells of 8 x 8, 9 directions) and, last, its constant. Written by tests/cvobj/genhog.py, token for token.',
     '   Licence: 3-clause BSD, Copyright (C) 2000-2008, Intel Corporation, (C) 2009, Willow Garage Inc. (see LICENSE next to this file). */',
     '#ifndef MOC_HOG_PEOPLE_DETECTOR_H', '#define MOC_HOG_PEOPLE_DETECTOR_H', '', 'static const float MOC_HOG_PEOPLE[3781] = {']
for i in range(0, len(nums), 8): o.append('    ' + ', '.join(nums[i:i + 8]) + ',')
o += ['};', '', '#endif', '']
open(sys.argv[2], 'w').write('\n'.join(o))
