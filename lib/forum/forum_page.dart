import 'package:floranity_mobile/forum/screens/post_creation.dart';
import 'package:floranity_mobile/forum/services/auth_state.dart';
import 'package:floranity_mobile/forum/widgets/login_popup.dart';
import 'package:flutter/material.dart';
import 'package:floranity_mobile/forum/widgets/forum_feed_tab.dart';
import 'package:provider/provider.dart';

enum ForumFeedType { homePage, myPost, likedPost, bookmarkedPost }

class ForumPage extends StatefulWidget {
  const ForumPage({super.key});

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  @override
  Widget build(BuildContext context) {
    bool loggedIn = context.watch<AuthState>().isLoggedIn;

    return Stack(
      children: [
        DefaultTabController(
          length: 4, 
          child: Builder(
            builder: (context) {
              return Column(
                children: [
                  TabBar(
                    isScrollable: true,
                    tabAlignment: .start,
                    onTap: (tabIndex) {
                      if (!loggedIn && tabIndex != 0) {
                        showLoginPopup(context);
                        DefaultTabController.of(context).animateTo(0);
                      }
                    },
                    tabs: [
                      Tab(text: 'Beranda'),
                      Tab(text: 'Post Saya'),
                      Tab(text: 'Post Disukai'),
                      Tab(text: 'Post Tersimpan'),
                    ]
                  ),
                  Expanded(child: TabBarView(
                    children: [
                      ForumFeedTab(type: ForumFeedType.homePage),
                      ForumFeedTab(type: ForumFeedType.myPost),
                      ForumFeedTab(type: ForumFeedType.likedPost),
                      ForumFeedTab(type: ForumFeedType.bookmarkedPost)
                    ]
                    )
                  )
                ],
              );
            }
          ) 
        ),

        Positioned(
          bottom: 10,
          right: 10,
          child: FilledButton(
            style: ButtonStyle(
              padding: WidgetStatePropertyAll(EdgeInsets.all(25.0)),
              shape: WidgetStatePropertyAll(CircleBorder()),
              backgroundColor: WidgetStatePropertyAll(Color.fromARGB(255, 20, 59, 48))
            ),
            onPressed:() {
              // if (!loggedIn) {
              //   showLoginPopup(context);
              //   return;
              // }
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => PostCreation())
              );
            }, 
            child: Icon(
              Icons.add,
              color: Colors.white,
            )
          )
        )
      ],
    );
  }
}

  

