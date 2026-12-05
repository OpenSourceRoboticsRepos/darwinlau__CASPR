% Octave shim for MATLAB xmlread: returns a Java org.w3c.dom.Document
% (CASPR uses the DOM API directly through the Java bridge).
function doc = xmlread(filename)
  f = javaMethod('newInstance', 'javax.xml.parsers.DocumentBuilderFactory');
  b = f.newDocumentBuilder();
  doc = b.parse(javaObject('java.io.File', filename));
end
