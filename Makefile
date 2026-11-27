CC=gcc
PACKAGE=ts2mpa
VERSION=0.3
CFLAGS=-g -Wall -DVERSION=$(VERSION)
LDFLAGS=



all: ts2mpa

ts2mpa: ts2mpa.o mpa_header.o
	$(CC) $(LDFLAGS) -o $@ $^

%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

ts2mpa.o: ts2mpa.h mpa_header.h
mpa_header.o: mpa_header.h

test: ts2mpa
	./tests/test.sh

clean:
	rm -f *.o ts2mpa
	
dist:
	distdir='$(PACKAGE)-$(VERSION)'; mkdir $$distdir || exit 1; \
	list=`git ls-files | grep -v '^\.git'`; for file in $$list; do \
		mkdir -p $$distdir/`dirname $$file` || exit 1; \
		cp -pR $$file $$distdir/$$file || exit 1; \
	done; \
	tar -zcf $$distdir.tar.gz $$distdir; \
	rm -fr $$distdir
	
	
.PHONY: all test clean dist
