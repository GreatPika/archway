# Design sources

- **Functions:** [NASA/TM-2008-215552, Appendix A design and code review
  checklists](https://ntrs.nasa.gov/api/citations/20090006959/downloads/20090006959.pdf),
  and [Martin Fowler, Split Loop](https://refactoring.com/catalog/splitLoop.html):
  a clear operation purpose and separation of independent work combined in one loop.
- **Classes:** [Robert C. Martin, The Single Responsibility Principle](https://blog.cleancoder.com/uncle-bob/2014/05/08/SingleReponsibilityPrinciple.html)
  groups things that change for the same reasons and separates independently
  changing responsibilities. [Martin Fowler, Combine Functions into Class](https://refactoring.com/catalog/combineFunctionsIntoClass.html)
  illustrates grouping behavior around common data; [Marcus and Poshyvanyk,
  sections 1–2](https://www.cs.wm.edu/~dposhyvanyk/pubs/marcusa-Cohesion.pdf)
  distinguish structural member relationships from conceptual cohesion.
- **Files/modules:** [Google Python Style Guide, section 3.16.2](https://google.github.io/styleguide/pyguide.html#3162-naming-conventions)
  groups related declarations; [Ousterhout, Modular Design, Information
  Hiding](https://web.stanford.edu/~ouster/cgi-bin/cs190-winter18/lecture.php?topic=modularDesign)
  examines the value, hidden knowledge and interface of a module.
- **Directories/packages:** [Google Go Best Practices, Package size](https://google.github.io/styleguide/go/best-practices.html#package-size)
  evaluates related types, actual consumers, useful package boundaries and file
  grouping. Language-specific layouts remain subject to the reviewed project's rules.

Recommendation safeguards follow [John Ousterhout, Modular Design, Classes Should
be Deep](https://web.stanford.edu/~ouster/cgi-bin/cs190-winter18/lecture.php?topic=modularDesign):
each interface adds complexity and small modules are not automatically better.
[Sandi Metz, The Wrong Abstraction](https://sandimetz.com/blog/2016/1/20/the-wrong-abstraction)
explains why repeated text alone is insufficient grounds for a shared abstraction.
The Changes/Audit modes, coverage inventory and completion statuses are PikaSkills
workflow choices.
